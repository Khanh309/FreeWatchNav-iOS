import Foundation
import MapKit
import CoreLocation
import CoreBluetooth
import UserNotifications
import AVFoundation
import UIKit

enum TravelMode: String, CaseIterable, Identifiable {
    case motorbike = "Xe máy"
    case car = "Ô tô"
    case walking = "Đi bộ"

    var id: String { rawValue }

    var mkType: MKDirectionsTransportType {
        switch self {
        case .motorbike, .car: return .automobile
        case .walking: return .walking
        }
    }
}

final class NavigationManager: NSObject, ObservableObject, CLLocationManagerDelegate, CBCentralManagerDelegate {
    @Published var userLocation: CLLocation?
    @Published var searchResults: [MKMapItem] = []
    @Published var activeRoute: MKRoute?
    @Published var destinationItem: MKMapItem?
    @Published var isNavigating: Bool = false

    @Published var currentArrow: String = "⬅️"
    @Published var currentInstruction: String = "Rẽ trái vào Nguyễn Huệ"
    @Published var distanceToTurnText: String = "150 m"
    @Published var etaSummaryText: String = "7 phút • 2.4 km"
    @Published var statusBadgeText: String = "Kết nối Mi Fitness"
    @Published var speedKmh: Int = 0
    @Published var travelMode: TravelMode = .motorbike
    @Published var isVoiceGuidanceEnabled: Bool = true
    @Published var isMiFitnessReady: Bool = false
    @Published var miFitnessFolderSummary: String = ""
    @Published var nearbyWatchName: String = ""
    @Published var errorMessage: String?

    private let locationManager = CLLocationManager()
    private var centralManager: CBCentralManager?
    private let synthesizer = AVSpeechSynthesizer()
    private var currentStepIndex = 0
    private var lastAlertKey = ""
    private var lastSpokenKey = ""
    private var lastBucket = -1
    private var lastAlertDate = Date.distantPast

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        locationManager.distanceFilter = 5
        locationManager.pausesLocationUpdatesAutomatically = false
    }

    func requestPermissions() {
        locationManager.requestAlwaysAuthorization()
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] _, _ in
            self?.refreshMiFitnessStatus()
        }
        locationManager.startUpdatingLocation()
        refreshMiFitnessStatus()
    }

    func refreshMiFitnessStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                let notifOk = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
                let hasMiFitness = (URL(string: "miwear://").map { UIApplication.shared.canOpenURL($0) } ?? false) ||
                    (URL(string: "xiaomiwear://").map { UIApplication.shared.canOpenURL($0) } ?? false)
                let ready = notifOk && hasMiFitness
                self?.isMiFitnessReady = ready
                if !(self?.isNavigating ?? false) {
                    self?.statusBadgeText = ready ? "Đã kết nối" : "Kết nối Mi Fitness"
                }
            }
        }
    }

    func search(query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let req = MKLocalSearch.Request()
        req.naturalLanguageQuery = trimmed
        if let loc = userLocation {
            req.region = MKCoordinateRegion(
                center: loc.coordinate,
                latitudinalMeters: 25000,
                longitudinalMeters: 25000
            )
        }
        MKLocalSearch(request: req).start { [weak self] response, _ in
            DispatchQueue.main.async {
                self?.searchResults = Array((response?.mapItems ?? []).prefix(5))
            }
        }
    }

    func startNavigation(to item: MKMapItem) {
        guard let startCoord = userLocation?.coordinate else {
            errorMessage = "Chưa lấy được vị trí GPS hiện tại. Hãy bật Vị trí cho app và thử lại."
            return
        }
        destinationItem = item
        searchResults = []

        let req = MKDirections.Request()
        req.source = MKMapItem(placemark: MKPlacemark(coordinate: startCoord))
        req.destination = item
        req.transportType = travelMode.mkType
        if travelMode == .motorbike {
            req.highwayPreference = .avoid
        }

        MKDirections(request: req).calculate { [weak self] response, error in
            guard let self else { return }
            DispatchQueue.main.async {
                guard let route = response?.routes.first else {
                    self.errorMessage = error?.localizedDescription ?? "Không tìm được tuyến đường."
                    return
                }
                self.activeRoute = route
                self.currentStepIndex = 0
                self.isNavigating = true
                self.statusBadgeText = "Đang dẫn"
                self.locationManager.allowsBackgroundLocationUpdates = true
                self.locationManager.startUpdatingLocation()
                self.updateStepDisplay(forceAlert: true)
            }
        }
    }

    func handleMiFitnessFolderURL(_ url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }

        if let bookmark = try? url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(bookmark, forKey: "mi_fitness_folder_bookmark")
        }

        let fm = FileManager.default
        let subitems = (try? fm.contentsOfDirectory(atPath: url.path)) ?? []
        let hasMiStructure = subitems.contains("DataBase") || subitems.contains("_userProfile") || subitems.contains("Market_Logs")

        if hasMiStructure {
            miFitnessFolderSummary = "Đã chọn thư mục Mi Fitness (\(subitems.count) mục)"
            isMiFitnessReady = true
            statusBadgeText = "Đã kết nối"
            startBleWatchScan()
        } else {
            errorMessage = "Thư mục vừa chọn không phải thư mục Mi Fitness (không thấy DataBase / _userProfile)."
        }
    }

    func startBleWatchScan() {
        if centralManager == nil {
            centralManager = CBCentralManager(delegate: self, queue: nil)
        } else if centralManager?.state == .poweredOn {
            centralManager?.scanForPeripherals(withServices: nil, options: nil)
        }
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn {
            central.scanForPeripherals(withServices: nil, options: nil)
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        let name = peripheral.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? ""
        if name.localizedCaseInsensitiveContains("Band") || name.localizedCaseInsensitiveContains("Xiaomi") || name.localizedCaseInsensitiveContains("Redmi") {
            DispatchQueue.main.async {
                self.nearbyWatchName = name
                self.statusBadgeText = name
            }
            central.stopScan()
        }
    }

    func stopNavigation() {
        isNavigating = false
        activeRoute = nil
        destinationItem = nil
        statusBadgeText = "Sẵn sàng"
        currentArrow = "⬅️"
        currentInstruction = "Rẽ trái vào Nguyễn Huệ"
        distanceToTurnText = "150 m"
        etaSummaryText = "7 phút • 2.4 km"
        lastSpokenKey = ""
        synthesizer.stopSpeaking(at: .immediate)
        locationManager.allowsBackgroundLocationUpdates = false
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
    }

    func handleIncomingURL(_ url: URL) {
        let raw = url.absoluteString
        let patterns = [
            #"geo:(-?\d+\.\d+),(-?\d+\.\d+)"#,
            #"@(-?\d+\.\d+),(-?\d+\.\d+)"#,
            #"[?&](?:q|ll|destination)=(-?\d+\.\d+),(-?\d+\.\d+)"#
        ]
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: raw, range: NSRange(raw.startIndex..., in: raw)),
               let r1 = Range(match.range(at: 1), in: raw),
               let r2 = Range(match.range(at: 2), in: raw),
               let lat = Double(raw[r1]),
               let lon = Double(raw[r2]) {
                let item = MKMapItem(placemark: MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon)))
                item.name = "Điểm đến từ liên kết"
                startNavigation(to: item)
                return
            }
        }
    }

    func sendTestWatchAlert() {
        pushWatchNotification(
            arrow: "➡️",
            distanceMeters: 120,
            instruction: "Rẽ phải vào Đường Lê Lợi",
            eta: "Còn 1.8 km • 5 phút (Test)",
            force: true
        )
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        DispatchQueue.main.async {
            self.userLocation = loc
            self.speedKmh = max(0, Int((loc.speed * 3.6).rounded()))
            if self.isNavigating {
                self.advanceIfNeeded(from: loc)
            }
        }
    }

    private func advanceIfNeeded(from loc: CLLocation) {
        guard let route = activeRoute, !route.steps.isEmpty else { return }

        while currentStepIndex < route.steps.count - 1 {
            let nextStep = route.steps[currentStepIndex + 1]
            let stepCoord = nextStep.polyline.coordinate
            let stepLoc = CLLocation(latitude: stepCoord.latitude, longitude: stepCoord.longitude)
            if loc.distance(from: stepLoc) < 30 {
                currentStepIndex += 1
            } else {
                break
            }
        }
        updateStepDisplay(forceAlert: false, currentLocation: loc)
    }

    private func updateStepDisplay(forceAlert: Bool, currentLocation: CLLocation? = nil) {
        guard let route = activeRoute, !route.steps.isEmpty else { return }
        let targetIdx = min(currentStepIndex + 1, route.steps.count - 1)
        let step = route.steps[targetIdx]

        let distMeters: Double
        if let loc = currentLocation ?? userLocation {
            let coord = step.polyline.coordinate
            distMeters = loc.distance(from: CLLocation(latitude: coord.latitude, longitude: coord.longitude))
        } else {
            distMeters = step.distance
        }

        let instr = step.instructions.isEmpty ? "Đi thẳng" : step.instructions
        let arrow = detectArrow(from: instr)
        let distText = Self.formatDistance(distMeters)
        let totalMin = max(1, Int((route.expectedTravelTime / 60.0).rounded()))
        let remText = "\(totalMin) phút • \(Self.formatDistance(route.distance))"

        currentArrow = arrow
        currentInstruction = instr
        distanceToTurnText = distText
        etaSummaryText = "\(remText) • \(speedKmh) km/h"

        pushWatchNotification(
            arrow: arrow,
            distanceMeters: distMeters,
            instruction: instr,
            eta: remText,
            force: forceAlert
        )
        speakTurnIfNeeded(instruction: instr, distanceMeters: distMeters)
    }

    private func speakTurnIfNeeded(instruction: String, distanceMeters: Double) {
        guard isVoiceGuidanceEnabled else { return }
        let bucket: String
        if distanceMeters <= 35 {
            bucket = "now"
        } else if distanceMeters <= 120 {
            bucket = "near"
        } else {
            bucket = "far"
        }
        let key = "\(instruction)|\(bucket)"
        guard key != lastSpokenKey else { return }
        lastSpokenKey = key

        let phrase: String
        switch bucket {
        case "now":
            phrase = instruction
        case "near":
            phrase = "Sau \(Int(distanceMeters.rounded())) mét, \(instruction)"
        default:
            phrase = "Đi tiếp \(Self.formatDistance(distanceMeters)), rồi \(instruction)"
        }

        let utterance = AVSpeechUtterance(string: phrase)
        utterance.voice = AVSpeechSynthesisVoice(language: "vi-VN") ?? AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        synthesizer.speak(utterance)
    }

    private func pushWatchNotification(
        arrow: String,
        distanceMeters: Double,
        instruction: String,
        eta: String,
        force: Bool
    ) {
        let key = "\(arrow)|\(instruction)"
        let bucket = distanceBucket(distanceMeters)
        let now = Date()

        let shouldSend = force ||
            key != lastAlertKey ||
            (bucket != lastBucket && bucket <= 2) ||
            now.timeIntervalSince(lastAlertDate) >= 20

        guard shouldSend else { return }

        lastAlertKey = key
        lastBucket = bucket
        lastAlertDate = now

        let content = UNMutableNotificationContent()
        content.title = "\(arrow) \(Self.formatDistance(distanceMeters)) • \(instruction)"
        content.body = eta
        content.sound = .default

        let req = UNNotificationRequest(
            identifier: "freewatchnav.turn.alert",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(req)
    }

    private func distanceBucket(_ meters: Double) -> Int {
        switch meters {
        case ...35: return 0
        case ...90: return 1
        case ...220: return 2
        case ...500: return 3
        default: return 4
        }
    }

    private func detectArrow(from text: String) -> String {
        let lower = text.lowercased()
        if lower.contains("u-turn") || lower.contains("quay đầu") { return "🔄" }
        if lower.contains("roundabout") || lower.contains("vòng xuyến") { return "🔄" }
        if lower.contains("left") || lower.contains("trái") { return "⬅️" }
        if lower.contains("right") || lower.contains("phải") { return "➡️" }
        if lower.contains("arrive") || lower.contains("destination") || lower.contains("đến") { return "🏁" }
        return "⬆️"
    }

    static func formatDistance(_ meters: Double) -> String {
        if meters >= 1000 {
            return String(format: "%.1f km", meters / 1000.0)
        }
        return "\(Int(meters.rounded())) m"
    }
}
