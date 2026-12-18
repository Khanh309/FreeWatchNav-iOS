import SwiftUI
import MapKit
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject var nav: NavigationManager
    @State private var selectedTab = 0
    @State private var searchQuery = ""
    @State private var isHudEnabled = true
    @State private var showMiConnectSheet = false
    @State private var showFolderPicker = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(red: 0.949, green: 0.957, blue: 0.969)
                .ignoresSafeArea()

            Group {
                if selectedTab == 0 {
                    watchTab
                } else if selectedTab == 1 {
                    navigationTab
                } else {
                    settingsTab
                }
            }

            bottomPillBar
        }
        .sheet(isPresented: $showMiConnectSheet) {
            MiFitnessConnectGuideSheet(
                onSelectFolder: {
                    showMiConnectSheet = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showFolderPicker = true
                    }
                },
                onOpenMiFitnessApp: { openMiFitness() }
            )
        }
        .sheet(isPresented: $showFolderPicker) {
            FolderPickerView { url in
                nav.handleMiFitnessFolderURL(url)
            }
        }
        .alert("Thông báo", isPresented: Binding(
            get: { nav.errorMessage != nil },
            set: { if !$0 { nav.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { nav.errorMessage = nil }
        } message: {
            Text(nav.errorMessage ?? "")
        }
    }

    // MARK: - TAB 1: ĐỒNG HỒ
    private var watchTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Đồng hồ")
                        .font(.system(size: 30, weight: .bold))
                    Spacer()
                    Button {
                        showMiConnectSheet = true
                    } label: {
                        HStack(spacing: 6) {
                            Text("B")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 24, height: 24)
                                .background(Color.orange)
                                .clipShape(Circle())
                            Text("Bands ⌄")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.blue)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white)
                        .cornerRadius(20)
                        .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
                    }
                }

                HStack {
                    Text(nav.nearbyWatchName.isEmpty ? "Xiaomi Smart Band 10" : nav.nearbyWatchName)
                        .font(.system(size: 15, weight: .semibold))
                    Spacer()
                    Text(nav.isMiFitnessReady ? "Đã kết nối" : "Đang kết nối...")
                        .font(.system(size: 13))
                        .foregroundColor(nav.isMiFitnessReady ? .green : .secondary)
                }

                // Capsule Band Preview + 2x2 Grid
                HStack(alignment: .top, spacing: 12) {
                    ZStack(alignment: .bottom) {
                        Image("MiWatchNav")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 126, height: 254)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Color(red: 0.18, green: 0.2, blue: 0.24), lineWidth: 5))

                        if nav.isNavigating {
                            VStack(spacing: 2) {
                                Text("\(nav.currentArrow) \(nav.distanceToTurnText)")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(.yellow)
                                Text(nav.currentInstruction)
                                    .font(.system(size: 10))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 6)
                            .background(Color.black.opacity(0.75))
                            .clipShape(Capsule())
                            .padding(6)
                        }
                    }
                    .frame(width: 126, height: 254)

                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            statTile(icon: "🔋", iconBg: .gray.opacity(0.6), title: "Pin", value: "—")
                            Button { isHudEnabled.toggle() } label: {
                                statTile(icon: "🖌️", iconBg: .orange, title: "HUD", value: isHudEnabled ? "Bật" : "Tắt")
                            }
                        }
                        HStack(spacing: 10) {
                            statTile(icon: "⊞", iconBg: .blue, title: "Ứng dụng", value: "1")
                            statTile(icon: "💾", iconBg: .indigo, title: "Bộ nhớ", value: "Free")
                        }
                    }
                }

                Button {
                    nav.sendTestWatchAlert()
                } label: {
                    HStack(spacing: 12) {
                        Text("⚙️")
                            .frame(width: 36, height: 36)
                            .background(Color.gray.opacity(0.25))
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Kiểm tra đồng bộ")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                            Text("Gửi chỉ đường thử lên Band 10")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.primary)
                        }
                        Spacer()
                        Text("›").font(.system(size: 20)).foregroundColor(.secondary)
                    }
                    .padding(14)
                    .background(Color.white)
                    .cornerRadius(20)
                }

                if !nav.isMiFitnessReady {
                    Button {
                        showMiConnectSheet = true
                    } label: {
                        HStack(spacing: 10) {
                            Text("?")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.blue)
                                .frame(width: 26, height: 26)
                                .overlay(Circle().stroke(Color.blue, lineWidth: 1.5))
                            Text("Hướng dẫn kết nối Mi Fitness")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(.blue)
                            Spacer()
                        }
                        .padding(14)
                        .background(Color.white)
                        .cornerRadius(20)
                    }
                }

                Text("Mi Fitness không đồng bộ được? Vuốt tắt rồi mở lại Mi Fitness.")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 4)

                Spacer(minLength: 90)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
        }
    }

    private func statTile(icon: String, iconBg: Color, title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(icon)
                .font(.system(size: 15))
                .frame(width: 32, height: 32)
                .background(iconBg)
                .clipShape(Circle())
            Spacer()
            Text(title)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
            Text(value)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.primary)
        }
        .frame(maxWidth: .infinity, minHeight: 106, alignment: .leading)
        .padding(12)
        .background(Color.white)
        .cornerRadius(20)
    }

    // MARK: - TAB 2: DẪN ĐƯỜNG
    private var navigationTab: some View {
        ZStack {
            AppleMapView(
                userLocation: nav.userLocation,
                route: nav.activeRoute,
                destination: nav.destinationItem
            )
            .ignoresSafeArea()

            VStack {
                if nav.isNavigating && isHudEnabled {
                    HStack(spacing: 12) {
                        Text(nav.currentArrow).font(.system(size: 32))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(nav.distanceToTurnText)
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(.yellow)
                            Text(nav.currentInstruction)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                            Text(nav.etaSummaryText)
                                .font(.system(size: 12))
                                .foregroundColor(.gray)
                        }
                        Spacer()
                        Button("Dừng") {
                            nav.stopNavigation()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.red, lineWidth: 1))
                        .foregroundColor(.red)
                    }
                    .padding(14)
                    .background(Color(red: 0.067, green: 0.094, blue: 0.153).opacity(0.95))
                    .cornerRadius(22)
                    .padding(.horizontal, 14)
                    .padding(.top, 10)
                }

                Spacer()

                // Right floating map controls
                HStack {
                    Spacer()
                    VStack(spacing: 10) {
                        Button { selectedTab = 0 } label: {
                            Text("⌚")
                                .frame(width: 42, height: 42)
                                .background(Color.white)
                                .clipShape(Circle())
                                .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
                        }
                        Button { nav.isVoiceGuidanceEnabled.toggle() } label: {
                            Text(nav.isVoiceGuidanceEnabled ? "🔊" : "🔇")
                                .frame(width: 42, height: 42)
                                .background(Color.white)
                                .clipShape(Circle())
                                .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
                        }
                    }
                    .padding(.trailing, 14)
                }

                // Bottom Sheet Search + POIs
                if !nav.isNavigating {
                    VStack(spacing: 10) {
                        Capsule()
                            .fill(Color.gray.opacity(0.35))
                            .frame(width: 36, height: 4)

                        HStack {
                            Text("🔍")
                            TextField("Tìm địa điểm hoặc địa chỉ", text: $searchQuery)
                                .submitLabel(.search)
                                .onSubmit { nav.search(query: searchQuery) }
                            Button("Đi") {
                                nav.search(query: searchQuery)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                            .font(.system(size: 13, weight: .semibold))
                        }
                        .padding(10)
                        .background(Color(red: 0.937, green: 0.949, blue: 0.965))
                        .cornerRadius(16)

                        Picker("Phương tiện", selection: $nav.travelMode) {
                            ForEach(TravelMode.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)

                        ForEach(nav.searchResults, id: \.self) { item in
                            Button {
                                nav.startNavigation(to: item)
                            } label: {
                                HStack {
                                    Text("📍 \(item.name ?? "Địa điểm")")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(.primary)
                                    Spacer()
                                }
                                .padding(10)
                                .background(Color(red: 0.937, green: 0.949, blue: 0.965))
                                .cornerRadius(12)
                            }
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                poiPill("⛽ Trạm xăng", query: "Trạm xăng")
                                poiPill("⚡ Trạm sạc", query: "Trạm sạc xe điện")
                                poiPill("☕ Cà phê", query: "Cà phê")
                                poiPill("🏥 Bệnh viện", query: "Bệnh viện")
                            }
                        }
                    }
                    .padding(14)
                    .padding(.bottom, 84)
                    .background(Color.white)
                    .cornerRadius(26)
                    .shadow(color: .black.opacity(0.1), radius: 10, y: -2)
                }
            }
        }
    }

    private func poiPill(_ label: String, query: String) -> some View {
        Button {
            searchQuery = query
            nav.search(query: query)
        } label: {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color(red: 0.937, green: 0.949, blue: 0.965))
                .cornerRadius(16)
        }
    }

    // MARK: - TAB 3: CÀI ĐẶT
    private var settingsTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Cài đặt")
                    .font(.system(size: 30, weight: .bold))

                VStack(spacing: 0) {
                    settingRow(icon: "🌐", title: "Ngôn ngữ", value: "Tiếng Việt")
                    Divider().padding(.leading, 52)
                    settingRow(icon: "📏", title: "Đơn vị đo", value: "m / km • km/h")
                    Divider().padding(.leading, 52)
                    Button {
                        nav.isVoiceGuidanceEnabled.toggle()
                    } label: {
                        settingRow(icon: "🔊", title: "Giọng đọc", value: nav.isVoiceGuidanceEnabled ? "Bật" : "Tắt")
                    }
                    Divider().padding(.leading, 52)
                    Button {
                        showMiConnectSheet = true
                    } label: {
                        settingRow(icon: "📁", title: "Thư mục Mi Fitness", value: nav.isMiFitnessReady ? "Đã chọn" : "Chưa chọn")
                    }
                    Divider().padding(.leading, 52)
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        settingRow(icon: "📍", title: "Quyền truy cập", value: nav.userLocation != nil ? "Đã cấp GPS" : "Cài đặt")
                    }
                }
                .background(Color.white)
                .cornerRadius(22)

                Text("FreeWatchNav v1.0 • Miễn phí 100%\nApple MapKit • Dành riêng cho Xiaomi Smart Band 10\nTác giả: Lê Duy Khánh - voanlaptrinh@gmail.com")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                    .padding(.bottom, 90)
            }
            .padding(18)
        }
    }

    private func settingRow(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 12) {
            Text(icon).font(.system(size: 18)).frame(width: 28)
            Text(title)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.primary)
            Spacer()
            Text(value)
                .font(.system(size: 14))
                .foregroundColor(.secondary)
            Text("›")
                .font(.system(size: 18))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    // MARK: - BOTTOM PILL BAR
    private var bottomPillBar: some View {
        HStack {
            tabButton(index: 0, icon: "⌚", title: "Đồng hồ")
            tabButton(index: 1, icon: "➤", title: "Dẫn đường")
            tabButton(index: 2, icon: "⚙️", title: "Cài đặt")
        }
        .frame(height: 62)
        .background(Color.white)
        .cornerRadius(31)
        .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
        .padding(.horizontal, 18)
        .padding(.bottom, 12)
    }

    private func openMiFitness() {
        if let url = URL(string: "miwear://"), UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        } else if let url2 = URL(string: "xiaomiwear://"), UIApplication.shared.canOpenURL(url2) {
            UIApplication.shared.open(url2)
        } else if let store = URL(string: "https://apps.apple.com/app/id1493500777") {
            UIApplication.shared.open(store)
        }
    }

    private func tabButton(index: Int, icon: String, title: String) -> some View {
        Button {
            selectedTab = index
        } label: {
            VStack(spacing: 2) {
                Text(icon).font(.system(size: 18))
                Text(title)
                    .font(.system(size: 11, weight: selectedTab == index ? .bold : .regular))
                    .foregroundColor(selectedTab == index ? .blue : .gray)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct AppleMapView: UIViewRepresentable {
    var userLocation: CLLocation?
    var route: MKRoute?
    var destination: MKMapItem?

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.showsUserLocation = true
        map.userTrackingMode = .follow
        map.delegate = context.coordinator
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        let coord = context.coordinator
        guard coord.lastRoute !== route || coord.lastDestination !== destination else { return }
        coord.lastRoute = route
        coord.lastDestination = destination

        map.removeOverlays(map.overlays)
        map.removeAnnotations(map.annotations.filter { !($0 is MKUserLocation) })

        if let route {
            map.addOverlay(route.polyline)
            map.setVisibleMapRect(
                route.polyline.boundingMapRect,
                edgePadding: UIEdgeInsets(top: 120, left: 40, bottom: 120, right: 40),
                animated: true
            )
        }
        if let dest = destination {
            let pin = MKPointAnnotation()
            pin.coordinate = dest.placemark.coordinate
            pin.title = dest.name
            map.addAnnotation(pin)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    class Coordinator: NSObject, MKMapViewDelegate {
        var lastRoute: MKRoute?
        var lastDestination: MKMapItem?

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let poly = overlay as? MKPolyline {
                let r = MKPolylineRenderer(polyline: poly)
                r.strokeColor = .systemBlue
                r.lineWidth = 6
                return r
            }
            return MKOverlayRenderer(overlay: overlay)
        }
    }
}

struct MiFitnessConnectGuideSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var step = 0
    let onSelectFolder: () -> Void
    let onOpenMiFitnessApp: () -> Void

    private let steps: [(title: String, desc: String)] = [
        ("Ghép đồng hồ trong Mi Fitness", "Đồng hồ phải đang kết nối với app Mi Fitness trên iPhone này."),
        ("Bấm Duyệt, rồi bấm Trên iPhone", "Màn này hiện ra sau khi bấm Chọn thư mục Mi Fitness ở trang cuối."),
        ("Bấm thư mục Mi Fitness", "Kéo xuống nếu chưa thấy. Chưa bấm Mở ở bước này."),
        ("Bấm Mở ở góc trên", "Để đồng hồ ở gần iPhone, FreeWatchNav sẽ đọc thông tin từ thư mục Mi Fitness.")
    ]

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Spacer()
                Text("Hướng dẫn kết nối")
                    .font(.system(size: 18, weight: .bold))
                Spacer()
                Button("✕") { dismiss() }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.primary)
            }
            .padding(.top, 16)

            Spacer()

            VStack(spacing: 12) {
                Text("Bước \(step + 1) / 4")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.blue)
                Text(steps[step].title)
                    .font(.system(size: 20, weight: .bold))
                    .multilineTextAlignment(.center)
                Text(steps[step].desc)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                if step == 0 {
                    Button("Mở app Mi Fitness") { onOpenMiFitnessApp() }
                        .font(.system(size: 14, weight: .semibold))
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .background(Color(red: 0.953, green: 0.961, blue: 0.973))
            .cornerRadius(22)

            Spacer()

            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { idx in
                    Capsule()
                        .fill(idx == step ? Color.blue : Color.gray.opacity(0.3))
                        .frame(width: idx == step ? 18 : 6, height: 6)
                }
            }

            if step < 3 {
                Button("Tiếp tục") {
                    withAnimation { step += 1 }
                }
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.blue)
                .cornerRadius(24)
            } else {
                Button("Chọn thư mục Mi Fitness") {
                    onSelectFolder()
                }
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.blue)
                .cornerRadius(24)
            }
        }
        .padding(20)
    }
}

struct FolderPickerView: UIViewControllerRepresentable {
    let onPick: (URL) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: (URL) -> Void
        init(onPick: @escaping (URL) -> Void) { self.onPick = onPick }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let url = urls.first {
                onPick(url)
            }
        }
    }
}
