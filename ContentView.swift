import SwiftUI
import FirebaseFirestore
import PencilKit
import AVFoundation
import PhotosUI
internal import Combine
import FirebaseAuth
import UserNotifications
import FirebaseMessaging


struct Message: Identifiable {
    let id: String
    let text: String
    let sender: String
    let timestamp: Date
}
struct BucketItem: Identifiable {
    let id: String
    let text: String
    let completed: Bool
    let sender: String
}
struct ContentView: View {

    @AppStorage("currentUser") private var currentUser = ""

    @State private var isLoggedIn = Auth.auth().currentUser != nil
    @State private var showLaunchScreen = true

    var body: some View {
        ZStack {
            if showLaunchScreen {
                LaunchScreenView()
            } else {
                if isLoggedIn {
                    MainTabView(
                        currentUser: $currentUser,
                        isLoggedIn: $isLoggedIn
                    )
                } else {
                    AuthView(
                        isLoggedIn: $isLoggedIn,
                        currentUser: $currentUser
                    )
                }
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                withAnimation {
                    showLaunchScreen = false
                }
            }

            setCurrentUserFromEmail()
            requestNotificationPermission()

            Messaging.messaging().token { token, error in
                if let error = error {
                    print("FCM token error: \(error.localizedDescription)")
                } else if let token = token {
                    print("FCM token: \(token)")
                }
            }
        }
    }

    func setCurrentUserFromEmail() {
        let email = Auth.auth().currentUser?.email?.lowercased() ?? ""

        if email.contains("vignesh") {
            currentUser = "Vignesh"
        } else if email.contains("lexi") {
            currentUser = "Lexi"
        } else {
            currentUser = "Vignesh"
        }
    }

    func requestNotificationPermission() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
                if granted {
                    print("Notifications allowed ❤️")
                } else {
                    print("Notifications denied")
                }
            }
    }
}

struct AuthView: View {

    @Binding var isLoggedIn: Bool
    @Binding var currentUser: String

    @State private var email = ""
    @State private var password = ""
    @State private var message = ""

    var body: some View {
        ZStack {

            Image("loginbg")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            Color.black.opacity(0.45)
                .ignoresSafeArea()

            VStack(spacing: 22) {

                Spacer()

                VStack(spacing: 8) {
                    Text("PairPulse")
                        .font(.system(size: 44, weight: .bold))
                        .foregroundColor(.white)

                    Text("Private app for Vignesh & Lexi")
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.8))
                }

                VStack(spacing: 14) {
                    TextField("Email", text: $email)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)

                    SecureField("Password", text: $password)
                        .textFieldStyle(RoundedBorderTextFieldStyle())

                    Button("Login") {
                        login()
                    }
                    .bold()
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.pink.opacity(0.85))
                    .foregroundColor(.white)
                    .cornerRadius(18)
                }
                .padding()
                .background(Color.black.opacity(0.45))
                .cornerRadius(24)
                .padding(.horizontal)

                Text(message)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                Spacer()
            }
            .padding()
        }
    }

    func login() {
        let lowerEmail = email.lowercased()

        if lowerEmail != "vignesh@pairpulse.com" &&
           lowerEmail != "lexi@pairpulse.com" {
            message = "This app is private ❤️"
            return
        }

        Auth.auth().signIn(withEmail: email, password: password) { result, error in
            if let error = error {
                message = error.localizedDescription
            } else {
                setUserFromEmail()
                message = "Logged in ❤️"
                isLoggedIn = true
            }
        }
    }

    func setUserFromEmail() {
        let lowerEmail = email.lowercased()

        if lowerEmail == "vignesh@pairpulse.com" {
            currentUser = "Vignesh"
        } else if lowerEmail == "lexi@pairpulse.com" {
            currentUser = "Lexi"
        }
    }
}

struct MainTabView: View {

    @Binding var currentUser: String
    @Binding var isLoggedIn: Bool

    var body: some View {
        TabView {
            NavigationView {
                MessagesView(currentUser: $currentUser)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("Logout") {
                                logout()
                            }
                        }
                    }
            }
            .tabItem {
                Image(systemName: "message.fill")
                Text("Messages")
            }

            SlateView()
                .tabItem {
                    Image(systemName: "pencil.tip")
                    Text("Slate")
                }
            BucketListView()
                .tabItem {
                    Image(systemName: "heart.text.square.fill")
                    Text("Bucket List")
                }

            MemoriesView()
                .tabItem {
                    Image(systemName: "photo.on.rectangle")
                    Text("Memories")
                }
        }
    }

    func logout() {
        do {
            try Auth.auth().signOut()
            currentUser = ""
            isLoggedIn = false
        } catch {
            print("Logout error: \(error.localizedDescription)")
        }
    }
}

struct MessagesView: View {

    let db = Firestore.firestore()

    @Binding var currentUser: String

    @State private var customMessage = ""
    @State private var messages: [Message] = []

    var body: some View {

        ZStack {

            Image("messagesbg")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            Color.black.opacity(0.45)
                .ignoresSafeArea()

            VStack(spacing: 12) {

                VStack(spacing: 4) {

                    Text("Messages")
                        .font(.largeTitle)
                        .bold()
                        .foregroundColor(.white)

                    Text("Logged in as \(currentUser)")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.75))
                }

                ScrollViewReader { proxy in

                    ScrollView {
                        VStack(spacing: 12) {

                            ForEach(messages) { message in

                                HStack {

                                    if message.sender == currentUser {
                                        Spacer()
                                    }

                                    VStack(alignment: .leading, spacing: 4) {

                                        Text(message.text)
                                            .font(.body)
                                            .foregroundColor(.white)

                                        Text("\(message.sender) • \(formatTime(message.timestamp))")
                                            .font(.caption2)
                                            .foregroundColor(.white.opacity(0.7))
                                    }
                                    .padding()
                                    .background(
                                        message.sender == currentUser
                                        ? Color.pink.opacity(0.85)
                                        : Color.black.opacity(0.45)
                                    )
                                    .cornerRadius(20)
                                    .frame(
                                        maxWidth: 260,
                                        alignment:
                                            message.sender == currentUser
                                            ? .trailing
                                            : .leading
                                    )

                                    if message.sender != currentUser {
                                        Spacer()
                                    }
                                }
                                .padding(.horizontal)
                                .id(message.id)
                            }
                        }
                        .padding(.vertical)
                    }

                    .onChange(of: messages.count) { oldValue, newValue in

                        if let lastMessage = messages.last {

                            withAnimation {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                }

                HStack {
                    Button("❤️") {
                        sendMessage("❤️")
                    }

                    Button("💭") {
                        sendMessage("Thinking of You 💭")
                    }

                    Button("🥺") {
                        sendMessage("I Miss You 🥺")
                    }

                    Button("☀️") {
                        sendMessage("Good Morning my sweet ☀️")
                    }

                    Button("🌙") {
                        sendMessage("Good Night mi amor 🌙")
                    }
                }
                .font(.title2)

                HStack {

                    TextField("Type your message...", text: $customMessage)
                        .padding()
                        .background(Color.white.opacity(0.12))
                        .cornerRadius(18)
                        .foregroundColor(.white)

                    Button("Send") {

                        if customMessage
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                            .isEmpty == false {

                            sendMessage(customMessage)
                            customMessage = ""
                            hideKeyboard()
                        }
                    }
                    .bold()
                    .foregroundColor(.white)
                }
                .padding()
            }
        }
        .onTapGesture {
            hideKeyboard()
        }
        .onAppear {
            listenForMessages()
        }
    }

    func sendMessage(_ message: String) {
        db.collection("messages").addDocument(data: [
            "text": message,
            "sender": currentUser,
            "timestamp": Timestamp()
        ])
    }

    func listenForMessages() {

        db.collection("messages")
            .order(by: "timestamp", descending: false)
            .limit(to: 50)
            .addSnapshotListener { snapshot, error in

                if let error = error {
                    print("Error reading messages: \(error.localizedDescription)")
                    return
                }

                messages = snapshot?.documents.map { document in

                    let data = document.data()

                    let firebaseTimestamp =
                        data["timestamp"] as? Timestamp

                    let date =
                        firebaseTimestamp?.dateValue() ?? Date()

                    return Message(
                        id: document.documentID,
                        text: data["text"] as? String ?? "",
                        sender: data["sender"] as? String ?? "Unknown",
                        timestamp: date
                    )

                } ?? []
            }
    }

    func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}


struct SlateView: View {

    let db = Firestore.firestore()

    @AppStorage("currentUser") private var currentUser = ""

    @State private var canvasView = PKCanvasView()
    @State private var partnerCanvasView = PKCanvasView()

    @State private var selectedColor = Color.blue
    @State private var penWidth: Double = 5
    @State private var currentTool = "pen"
    @State private var selectedTab = "mine"
    @State private var statusMessage = ""

    var partnerName: String {
        currentUser == "Vignesh" ? "Lexi" : "Vignesh"
    }

    var body: some View {
        VStack(spacing: 12) {

            Text("Slate")
                .font(.largeTitle)
                .bold()

            Picker("Slate Type", selection: $selectedTab) {
                Text("My Slate").tag("mine")
                Text(currentUser == "Vignesh" ? "Her Slate" : "His Slate").tag("partner")
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            if statusMessage.isEmpty == false {
                Text(statusMessage)
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            if selectedTab == "mine" {

                Text("Draw something for \(partnerName) ✏️")
                    .font(.headline)
                    .foregroundColor(.gray)

                HStack(spacing: 12) {
                    Button("✏️ Pen") {
                        currentTool = "pen"
                    }
                    .padding()
                    .background(currentTool == "pen" ? Color.blue : Color.gray.opacity(0.2))
                    .foregroundColor(currentTool == "pen" ? .white : .black)
                    .cornerRadius(12)

                    Button("🧽 Eraser") {
                        currentTool = "eraser"
                    }
                    .padding()
                    .background(currentTool == "eraser" ? Color.blue : Color.gray.opacity(0.2))
                    .foregroundColor(currentTool == "eraser" ? .white : .black)
                    .cornerRadius(12)

                    Button("Clear") {
                        canvasView.drawing = PKDrawing()
                        statusMessage = "Slate cleared"
                    }
                    .padding()
                    .background(Color.red.opacity(0.15))
                    .foregroundColor(.red)
                    .cornerRadius(12)
                }

                Button("Send Slate") {
                    sendSlate()
                }
                .bold()
                .padding(.vertical, 4)

                ColorPicker("Ink Color", selection: $selectedColor)
                    .padding(.horizontal)

                VStack {
                    Text("Pen Size: \(Int(penWidth))")
                        .font(.caption)
                        .foregroundColor(.gray)

                    Slider(value: $penWidth, in: 1...20)
                        .padding(.horizontal)
                }

                DrawingCanvas(
                    canvasView: $canvasView,
                    selectedColor: selectedColor,
                    penWidth: penWidth,
                    currentTool: currentTool
                )
                .frame(height: 360)
                .background(Color.white)
                .cornerRadius(20)
                .shadow(radius: 4)
                .padding(.horizontal)

            } else {

                Text(currentUser == "Vignesh" ? "Lexi's Latest Slate ❤️" : "Vignesh's Latest Slate ❤️")
                    .font(.headline)
                    .foregroundColor(.gray)

                DrawingCanvas(
                    canvasView: $partnerCanvasView,
                    selectedColor: .black,
                    penWidth: 5,
                    currentTool: "pen"
                )
                .frame(height: 430)
                .background(Color.white)
                .cornerRadius(20)
                .shadow(radius: 4)
                .padding()
                .disabled(true)

                Text("This updates automatically when \(partnerName) sends a new slate.")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
        }
        .onAppear {
            listenForPartnerSlate()
        }
    }

    func sendSlate() {
        if canvasView.drawing.bounds.isEmpty {
            statusMessage = "Write something first ✏️"
            return
        }

        let drawingData = canvasView.drawing.dataRepresentation()
        let base64Drawing = drawingData.base64EncodedString()

        db.collection("slates").addDocument(data: [
            "drawing": base64Drawing,
            "sender": currentUser,
            "timestamp": Timestamp()
        ]) { error in

            if let error = error {
                statusMessage = "Error sending slate: \(error.localizedDescription)"
            } else {
                statusMessage = "Slate sent successfully ❤️"
                canvasView.drawing = PKDrawing()
            }
        }
    }

    func listenForPartnerSlate() {
        db.collection("slates")
            .order(by: "timestamp", descending: true)
            .limit(to: 20)
            .addSnapshotListener { snapshot, error in

                if let error = error {
                    statusMessage = "Could not load slate right now"
                    print("Slate listener error: \(error.localizedDescription)")
                    return
                }

                guard let documents = snapshot?.documents else {
                    statusMessage = "No slates found yet"
                    return
                }

                let partnerDocument = documents.first { document in
                    let data = document.data()
                    return data["sender"] as? String == partnerName
                }

                guard let document = partnerDocument else {
                    statusMessage = "No slate found from \(partnerName)"
                    return
                }

                guard let base64Drawing = document.data()["drawing"] as? String else {
                    statusMessage = "Slate data missing"
                    return
                }

                guard let drawingData = Data(base64Encoded: base64Drawing) else {
                    statusMessage = "Could not decode slate"
                    return
                }

                do {
                    partnerCanvasView.drawing = try PKDrawing(data: drawingData)
                    statusMessage = "\(partnerName)'s latest slate loaded ❤️"
                } catch {
                    statusMessage = "Could not open slate"
                }
            }
    }
}
struct DrawingCanvas: UIViewRepresentable {

    @Binding var canvasView: PKCanvasView
    var selectedColor: Color
    var penWidth: Double
    var currentTool: String

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.drawingPolicy = .anyInput
        canvasView.backgroundColor = UIColor.white
        canvasView.isOpaque = true
        canvasView.minimumZoomScale = 1
        canvasView.maximumZoomScale = 1
        canvasView.alwaysBounceVertical = false
        canvasView.alwaysBounceHorizontal = false
        updateTool()
        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        updateTool()
    }

    func updateTool() {
        if currentTool == "eraser" {
            canvasView.tool = PKEraserTool(.bitmap)
        } else {
            let uiColor = UIColor(cgColor: selectedColor.cgColor ?? UIColor.blue.cgColor)

            canvasView.tool = PKInkingTool(
                .pen,
                color: uiColor,
                width: penWidth
            )
        }
    }
}

struct MemoryItem: Identifiable {
    let id = UUID()
    let imageNames: [String]
    let title: String
    let poem: String
    let color: Color
}

struct SongItem: Identifiable {
    let id = UUID()
    let title: String
    let audioFile: String
}

struct SharedMemory: Identifiable {
    var id: String
    var imageBase64: String
    var sender: String
    var timestamp: Date
}


struct DailyPoemView: View {

    let poems = [
        "Even when we are apart, you still feel like the closest part of my day.",
        "Some people feel like home, even through a screen. You are that feeling for me.",
        "Every photo becomes a tiny window where distance feels a little smaller.",
        "You are my favorite thought in the middle of an ordinary day.",
        "If love could travel through screens, mine would find you every morning.",
        "No matter how far you are, you still have the closest place in my heart.",
        "One day distance will just be a story we tell while sitting next to each other."
    ]

    var todayPoem: String {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        return poems[day % poems.count]
    }

    var body: some View {
        VStack(spacing: 8) {
            Text("Today’s Love Poem ❤️")
                .font(.headline)
                .foregroundColor(.white)

            Text(todayPoem)
                .font(.body)
                .foregroundColor(.white.opacity(0.85))
                .multilineTextAlignment(.center)
                .lineSpacing(5)
                .padding(.horizontal)
        }
    }
}






struct MemoriesView: View {

    @AppStorage("currentUser") private var currentUser = ""

    @State private var currentPhotoIndex = 0
    @State private var selectedSongIndex = 0

    @State private var audioPlayer: AVAudioPlayer?
    @State private var isPlaying = false
    @State private var isSlideshowPlaying = false

    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var uploadedMemories: [SharedMemory] = []

    @State private var statusMessage = ""

    let db = Firestore.firestore()

    let slideshowTimer = Timer.publish(
        every: 4,
        on: .main,
        in: .common
    ).autoconnect()

    let songs = [
        SongItem(title: "Oh Darling", audioFile: "song1"),
        SongItem(title: "Forever", audioFile: "song2"),
        SongItem(title: "With You", audioFile: "song3")
    ]

    let poem = """
    Even when the miles sit between us,
    you still feel close in the quiet parts of my day.

    Every picture becomes a small window,
    reminding me that distance never wins against us.
    """

    var body: some View {

        ScrollView {
            VStack(spacing: 22) {

                VStack(spacing: 6) {
                    Text("Memories")
                        .font(.largeTitle)
                        .bold()

                    Text("Photos, songs, and little moments")
                        .font(.headline)
                        .foregroundColor(.gray)
                }

                PhotosPicker(
                    selection: $selectedItems,
                    maxSelectionCount: 20,
                    matching: .images
                ) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Photos")
                    }
                    .bold()
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.pink.opacity(0.25))
                    .cornerRadius(18)
                }
                .padding(.horizontal)
                .onChange(of: selectedItems) { oldValue, newValue in
                    loadPhotos()
                }

                if statusMessage.isEmpty == false {
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundColor(.gray)
                }

                ZStack {
                    RoundedRectangle(cornerRadius: 32)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.purple.opacity(0.35),
                                    Color.black.opacity(0.88)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(color: .black.opacity(0.25), radius: 12)

                    VStack(spacing: 18) {

                        if uploadedMemories.isEmpty {
                            RoundedRectangle(cornerRadius: 24)
                                .fill(Color.white.opacity(0.12))
                                .frame(height: 280)
                                .overlay(
                                    VStack(spacing: 10) {
                                        Image(systemName: "photo.on.rectangle")
                                            .font(.system(size: 45))
                                            .foregroundColor(.white.opacity(0.8))

                                        Text("Add your first memory")
                                            .foregroundColor(.white.opacity(0.85))
                                            .bold()
                                    }
                                )
                                .padding(.horizontal)
                        } else {
                            if let data = Data(base64Encoded: uploadedMemories[currentPhotoIndex].imageBase64),
                               let uiImage = UIImage(data: data) {

                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 280)
                                    .cornerRadius(24)
                                    .padding(.horizontal)
                            }
                        }

                        Text("Our Little World")
                            .font(.title2)
                            .bold()
                            .foregroundColor(.white)

                        DailyPoemView()

                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.white.opacity(0.12))
                            .frame(height: 95)
                            .overlay(
                                HStack(spacing: 18) {
                                    Button(action: toggleMusic) {
                                        Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                                            .font(.system(size: 42))
                                            .foregroundColor(.white)
                                    }

                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("Now Playing")
                                            .font(.caption)
                                            .foregroundColor(.white.opacity(0.7))

                                        Text(songs[selectedSongIndex].title)
                                            .font(.headline)
                                            .foregroundColor(.white)
                                    }

                                    Spacer()
                                }
                                .padding(.horizontal)
                            )
                            .padding(.horizontal)

                        Picker("Choose Song", selection: $selectedSongIndex) {
                            ForEach(0..<songs.count, id: \.self) { index in
                                Text(songs[index].title).tag(index)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal)
                        .onChange(of: selectedSongIndex) { oldValue, newValue in
                            stopMusic()
                        }
                    }
                    .padding(.vertical)
                }
                .padding(.horizontal)

                HStack(spacing: 18) {
                    Button(action: previousPhoto) {
                        HStack {
                            Image(systemName: "arrow.left")
                            Text("Photo")
                        }
                        .padding()
                        .frame(width: 120)
                        .background(Color.white.opacity(0.08))
                        .cornerRadius(18)
                    }

                    Button {
                        isSlideshowPlaying.toggle()
                    } label: {
                        HStack {
                            Image(systemName: isSlideshowPlaying ? "pause.fill" : "play.fill")
                            Text(isSlideshowPlaying ? "Stop" : "Start")
                        }
                        .padding()
                        .frame(width: 120)
                        .background(Color.pink.opacity(0.25))
                        .cornerRadius(18)
                    }

                    Button(action: nextPhoto) {
                        HStack {
                            Text("Photo")
                            Image(systemName: "arrow.right")
                        }
                        .padding()
                        .frame(width: 120)
                        .background(Color.white.opacity(0.08))
                        .cornerRadius(18)
                    }
                }

                Text(uploadedMemories.isEmpty ? "0 photos" : "\(currentPhotoIndex + 1) of \(uploadedMemories.count)")
                    .font(.caption)
                    .foregroundColor(.gray)

                HStack(spacing: 16) {
                    Button("Remove Current") {
                        deleteCurrentPhoto()
                    }
                    .font(.caption)
                    .foregroundColor(.red)

                    Button("Remove All") {
                        deleteAllPhotos()
                    }
                    .font(.caption)
                    .foregroundColor(.red)
                }

                Spacer(minLength: 90)
            }
            .padding(.top)
        }
        .onAppear {
            fetchMemories()
        }
        .onReceive(slideshowTimer) { _ in
            if isSlideshowPlaying {
                nextPhoto()
            }
        }
        .animation(.easeInOut(duration: 0.35), value: currentPhotoIndex)
    }

    func loadPhotos() {
        guard selectedItems.isEmpty == false else { return }

        for item in selectedItems {
            item.loadTransferable(type: Data.self) { result in
                switch result {
                case .success(let data):
                    guard let data,
                          let uiImage = UIImage(data: data)
                    else { return }

                    DispatchQueue.main.async {
                        uploadMemory(image: uiImage)
                    }

                case .failure(let error):
                    DispatchQueue.main.async {
                        statusMessage = "Some photos failed to upload"
                        print("Photo picker error: \(error.localizedDescription)")
                    }
                }
            }
        }

        selectedItems = []
    }

    func uploadMemory(image: UIImage) {
        guard let compressedData = image.jpegData(compressionQuality: 0.20) else {
            statusMessage = "Could not prepare photo"
            return
        }

        let base64String = compressedData.base64EncodedString()

        db.collection("memories").addDocument(data: [
            "imageBase64": base64String,
            "sender": currentUser,
            "timestamp": Timestamp()
        ]) { error in
            if let error = error {
                statusMessage = "Could not upload photo"
                print("Upload error: \(error.localizedDescription)")
            } else {
                statusMessage = "Memory added ❤️"
            }
        }
    }

    func fetchMemories() {
        db.collection("memories")
            .order(by: "timestamp", descending: false)
            .addSnapshotListener { snapshot, error in

                if let error = error {
                    print("Memory fetch error: \(error.localizedDescription)")
                    return
                }

                guard let documents = snapshot?.documents else { return }

                uploadedMemories = documents.map { doc in
                    let data = doc.data()

                    return SharedMemory(
                        id: doc.documentID,
                        imageBase64: data["imageBase64"] as? String ?? "",
                        sender: data["sender"] as? String ?? "",
                        timestamp: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date()
                    )
                }

                if currentPhotoIndex >= uploadedMemories.count {
                    currentPhotoIndex = max(uploadedMemories.count - 1, 0)
                }
            }
    }

    func deleteCurrentPhoto() {
        guard uploadedMemories.isEmpty == false else {
            statusMessage = "No photo to remove"
            return
        }

        let memoryToDelete = uploadedMemories[currentPhotoIndex]

        db.collection("memories").document(memoryToDelete.id).delete { error in
            if let error = error {
                statusMessage = "Could not remove photo"
                print("Delete error: \(error.localizedDescription)")
            } else {
                statusMessage = "Photo removed"
            }
        }
    }

    func deleteAllPhotos() {
        guard uploadedMemories.isEmpty == false else {
            statusMessage = "No photos to remove"
            return
        }

        for memory in uploadedMemories {
            db.collection("memories").document(memory.id).delete()
        }

        currentPhotoIndex = 0
        statusMessage = "All photos removed"
    }

    func toggleMusic() {
        if isPlaying {
            audioPlayer?.pause()
            isPlaying = false
        } else {
            playSelectedSong()
        }
    }

    func playSelectedSong() {
        let songName = songs[selectedSongIndex].audioFile

        guard let url = Bundle.main.url(forResource: songName, withExtension: "mp3") else {
            print("Could not find \(songName).mp3")
            return
        }

        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.play()
            isPlaying = true
        } catch {
            print("Audio error: \(error.localizedDescription)")
        }
    }

    func nextPhoto() {
        guard uploadedMemories.isEmpty == false else { return }

        let count = uploadedMemories.count
        currentPhotoIndex = (currentPhotoIndex + 1) % count
    }

    func previousPhoto() {
        guard uploadedMemories.isEmpty == false else { return }

        let count = uploadedMemories.count
        currentPhotoIndex = currentPhotoIndex == 0 ? count - 1 : currentPhotoIndex - 1
    }

    func stopMusic() {
        audioPlayer?.stop()
        audioPlayer = nil
        isPlaying = false
    }
}

struct BucketListView: View {

    let db = Firestore.firestore()

    @AppStorage("currentUser") private var currentUser = ""

    @State private var newItem = ""
    @State private var bucketItems: [BucketItem] = []

    var body: some View {

        ZStack {

            LinearGradient(
                colors: [
                    Color.pink.opacity(0.2),
                    Color.purple.opacity(0.3),
                    Color.black.opacity(0.9)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 20) {

                Text("Bucket List ❤️")
                    .font(.largeTitle)
                    .bold()
                    .foregroundColor(.white)

                Text("Dreams, plans and adventures together")
                    .foregroundColor(.white.opacity(0.7))

                HStack {

                    TextField("Add a new goal...", text: $newItem)
                        .padding()
                        .background(Color.white.opacity(0.15))
                        .cornerRadius(16)
                        .foregroundColor(.white)

                    Button {

                        addItem()

                    } label: {

                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 34))
                            .foregroundColor(.pink)
                    }
                }
                .padding(.horizontal)

                ScrollView {

                    VStack(spacing: 12) {

                        ForEach(bucketItems) { item in

                            HStack {

                                Button {

                                    toggleItem(item)

                                } label: {

                                    Image(
                                        systemName:
                                            item.completed
                                        ? "checkmark.circle.fill"
                                        : "circle"
                                    )
                                    .font(.title2)
                                    .foregroundColor(
                                        item.completed
                                        ? .green
                                        : .white
                                    )
                                }

                                Text(item.text)
                                    .foregroundColor(.white)
                                    .strikethrough(item.completed)

                                Spacer()

                                Button {

                                    deleteItem(item)

                                } label: {

                                    Image(systemName: "trash")
                                        .foregroundColor(.red)
                                }
                            }
                            .padding()
                            .background(Color.white.opacity(0.1))
                            .cornerRadius(18)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.top)
        }
        .onAppear {
            listenForBucketList()
        }
    }

    func addItem() {

        let trimmed = newItem.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard trimmed.isEmpty == false else {
            return
        }

        db.collection("bucketlist").addDocument(data: [
            "text": trimmed,
            "completed": false,
            "sender": currentUser,
            "timestamp": Timestamp()
        ])

        newItem = ""
    }

    func listenForBucketList() {

        db.collection("bucketlist")
            .order(by: "timestamp", descending: false)
            .addSnapshotListener { snapshot, error in

                guard let documents = snapshot?.documents else {
                    return
                }

                bucketItems = documents.map { doc in

                    let data = doc.data()

                    return BucketItem(
                        id: doc.documentID,
                        text: data["text"] as? String ?? "",
                        completed: data["completed"] as? Bool ?? false,
                        sender: data["sender"] as? String ?? ""
                    )
                }
            }
    }

    func toggleItem(_ item: BucketItem) {

        db.collection("bucketlist")
            .document(item.id)
            .updateData([
                "completed": !item.completed
            ])
    }

    func deleteItem(_ item: BucketItem) {

        db.collection("bucketlist")
            .document(item.id)
            .delete()
    }
}























#if canImport(UIKit)
extension View {
    func hideKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
}
#endif

#Preview {
    ContentView()
}
