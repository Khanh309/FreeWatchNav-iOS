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
            Color(red: 0.953, green: 0.961, blue: 0.973)
                .ignoresSafeArea()

            Group {
                if selectedTab == 0 {
                    homeTab
                } else if selectedTab == 1 {
                    mapTab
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

    private var homeTab: some View {
        ScrollView {
            VStack(spacing: 14) {
                headerView
                watchPreviewSection
                if !nav.isMiFitnessReady {
                    Button {
                        showMiConnectSheet = true
                    } label: {
                        Text("Kết nối lại với Mi Fitness")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.blue)
                            .cornerRadius(16)
                    }
                }
                searchCard
                featureRow
                Spacer(minLength: 90)
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
        }
    }

    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("FreeWatchNav")
                    .font(.system(size: 23, weight: .bold))
                    .foregroundColor(Color(red: 0.067, green: 0.094, blue: 0.153))
                Text("Miễn phí 100% • Đồng hồ Mi (Mi Fitness)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.blue)
            }
            Spacer()
            HStack(spacing: 8) {
                Text("G")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 24, height: 24)
                    .background(Color.blue)
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 0) {
                    Text("Đồng hồ Mi")
                        .font(.system(size: 12, weight: .bold))
                    Text(nav.statusBadgeText)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Color.white)
            .cornerRadius(20)
            .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
        }
    }

    private var watchPreviewSection: some View {
        ZStack(alignment: .topTrailing) {
            ZStack(alignment: .bottom) {
                Image("MiWatchNav")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 176, height: 176)
                    .clipShape(RoundedRectangle(cornerRadius: 28))

                if nav.isNavigating {
                    VStack(spacing: 2) {
                        Text("\(nav.currentArrow) \(nav.distanceToTurnText)")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.yellow)
                        Text(nav.currentInstruction)
                            .font(.system(size: 11))
                            .foregroundColor(.white)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 8)
                    .background(Color(red: 0.06, green: 0.09, blue: 0.16).opacity(0.88))
                    .cornerRadius(16)
                    .padding(6)
                }
            }
            .frame(width: 176, height: 176)
            .frame(maxWidth: .infinity)

            VStack(spacing: 4) {
                Text("HUD")
                    .font(.system(size: 12, weight: .bold))
                Toggle("", isOn: $isHudEnabled)
                    .labelsHidden()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.white)
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
        }
        .padding(.vertical, 4)
    }

    private var searchCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("🔍")
                TextField("Bạn muốn đi đâu?", text: $searchQuery)
                    .submitLabel(.search)
                    .onSubmit { nav.search(query: searchQuery) }
                Button("Tìm") {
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
                    selectedTab = 1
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

            HStack(spacing: 8) {
                Text("📍")
                VStack(alignment: .leading) {
                    Text("Vị trí hiện tại")
                        .font(.system(size: 13, weight: .bold))
                    Text(nav.userLocation != nil ? "Đã sẵn sàng GPS" : "Đang tìm tín hiệu GPS...")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }

    private var featureRow: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
            Button {
                nav.sendTestWatchAlert()
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("⌚")
                        .frame(width: 36, height: 36)
                        .background(Color.indigo)
                        .clipShape(Circle())
                    Text("Đồng hồ Mi")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Text("Test Mi Watch")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.primary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color.white)
                .cornerRadius(20)
                .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
            }

            Button {
                openMiFitness()
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("⚙️")
                        .frame(width: 36, height: 36)
                        .background(Color.green)
                        .clipShape(Circle())
                    Text("Kết nối")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Text("Mở Mi Fitness")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.primary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color.white)
                .cornerRadius(20)
                .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
            }
        }

        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Giọng nói")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                Text("Đọc chỉ đường tiếng Việt")
                    .font(.system(size: 14, weight: .bold))
            }
            Spacer()
            Toggle("", isOn: $nav.isVoiceGuidanceEnabled)
                .labelsHidden()
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(18)
        .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
        }
    }

    private var mapTab: some View {
        ZStack(alignment: .top) {
            AppleMapView(
                userLocation: nav.userLocation,
                route: nav.activeRoute,
                destination: nav.destinationItem
            )
            .ignoresSafeArea()

            if nav.isNavigating && isHudEnabled {
                HStack(spacing: 12) {
                    Text(nav.currentArrow)
                        .font(.system(size: 34))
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
                .padding(.top, 12)
            } else if !nav.isNavigating {
                VStack(spacing: 6) {
                    HStack {
                        Text("🔍")
                        TextField("Tìm điểm đến trên bản đồ...", text: $searchQuery)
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
                    .background(Color.white)
                    .cornerRadius(24)
                    .shadow(color: .black.opacity(0.1), radius: 6, y: 2)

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
                            .background(Color.white)
                            .cornerRadius(14)
                            .shadow(color: .black.opacity(0.06), radius: 3, y: 1)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)
            }
        }
    }

    private var settingsTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cài đặt")
                        .font(.system(size: 24, weight: .bold))
                    Text("Đồng bộ Xiaomi Smart Band 10 qua Mi Fitness")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }

                Text("KẾT NỐI ĐỒNG HỒ MI")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.secondary)
                    .padding(.top, 4)

                VStack(spacing: 0) {
                    Button {
                        showMiConnectSheet = true
                    } label: {
                        HStack(spacing: 12) {
                            Text("M")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 36, height: 36)
                                .background(Color.blue)
                                .clipShape(Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Chọn thư mục Mi Fitness")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.primary)
                                Text(nav.miFitnessFolderSummary.isEmpty ? "Duyệt -> Trên iPhone -> Mi Fitness -> Mở" : nav.miFitnessFolderSummary)
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Text("›")
                                .font(.system(size: 22))
                                .foregroundColor(.secondary)
                        }
                        .padding(16)
                    }

                    Divider().padding(.leading, 64)

                    Button {
                        nav.sendTestWatchAlert()
                    } label: {
                        HStack(spacing: 12) {
                            Text("⌚")
                                .frame(width: 36, height: 36)
                                .background(Color.indigo)
                                .clipShape(Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Gửi chỉ đường thử lên Band 10")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.primary)
                                Text("Kiểm tra rung và mũi tên trên cổ tay")
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Text("›")
                                .font(.system(size: 22))
                                .foregroundColor(.secondary)
                        }
                        .padding(16)
                    }
                }
                .background(Color.white)
                .cornerRadius(20)

                Text("QUYỀN HỆ THỐNG")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.secondary)
                    .padding(.top, 4)

                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Quyền Vị trí & Thông báo iPhone")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.primary)
                            Text("Chọn Vị trí 'Luôn cho phép' để dẫn đường nền")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(nav.isMiFitnessReady ? "Đã bật" : "Cài đặt")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(nav.isMiFitnessReady ? .green : .blue)
                    }
                    .padding(16)
                    .background(Color.white)
                    .cornerRadius(20)
                }

                Text("FreeWatchNav v1.0 • Miễn phí 100%\nApple MapKit • Dành riêng cho Đồng hồ Mi\nTác giả: Lê Duy Khánh - voanlaptrinh@gmail.com")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                    .padding(.bottom, 80)
            }
            .padding(18)
        }
    }

    private var bottomPillBar: some View {
        HStack {
            tabButton(index: 0, icon: "🏠", title: "Trang chủ")
            tabButton(index: 1, icon: "🗺️", title: "Bản đồ")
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
