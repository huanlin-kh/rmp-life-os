//
//  AntiCheatMilestoneProofCapture.swift
//  mylifeos
//
//  里程碑防伪凭证：仅摄像头、实况照片优先、动态水印与 EXIF 相机特征粗检。
//

import AVFoundation
import ImageIO
import SwiftUI
import UIKit

// MARK: - EXIF（相机痕迹粗检）

enum ProofAntiCheatExifGate {
    /// 若缺少 TIFF/EXIF 中常见的机身或镜头字段，多半是截屏/AI 合成等「无光学链路」图。
    static func passesCameraHardwareHeuristic(jpegData: Data) -> Bool {
        guard let src = CGImageSourceCreateWithData(jpegData as CFData, nil),
              CGImageSourceGetCount(src) >= 1,
              let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [String: Any] else {
            return false
        }

        let tiff = props[kCGImagePropertyTIFFDictionary as String] as? [String: Any]
        let exif = props[kCGImagePropertyExifDictionary as String] as? [String: Any]

        let tiffModel = (tiff?[kCGImagePropertyTIFFModel as String] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let tiffMake = (tiff?[kCGImagePropertyTIFFMake as String] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let lensModel = (exif?[kCGImagePropertyExifLensModel as String] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let lensMake = (exif?[kCGImagePropertyExifLensMake as String] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if !tiffModel.isEmpty || !tiffMake.isEmpty || !lensModel.isEmpty || !lensMake.isEmpty {
            return true
        }

        if let lensSpec = exif?[kCGImagePropertyExifLensSpecification as String] as? [Any], !lensSpec.isEmpty {
            return true
        }

        return false
    }
}

// MARK: - 动态水印

enum ProofWatermarkComposer {
    static func apply(to image: UIImage, lines: [String]) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = image.scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        return renderer.image { ctx in
            image.draw(in: CGRect(origin: .zero, size: image.size))
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 2
            paragraph.alignment = .right
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: max(10, min(image.size.width, image.size.height) * 0.028), weight: .semibold),
                .foregroundColor: UIColor.white,
                .paragraphStyle: paragraph,
                .strokeColor: UIColor.black.withAlphaComponent(0.55),
                .strokeWidth: -2,
            ]
            let block = (lines as [String]).joined(separator: "\n") as NSString
            let textSize = block.boundingRect(
                with: CGSize(width: image.size.width * 0.82, height: image.size.height),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: attrs,
                context: nil
            ).integral.size
            let pad: CGFloat = 12
            let boxW = min(image.size.width - pad * 2, textSize.width + pad * 2)
            let boxH = min(image.size.height - pad * 2, textSize.height + pad * 2)
            let origin = CGPoint(x: image.size.width - boxW - pad, y: image.size.height - boxH - pad)
            let box = CGRect(origin: origin, size: CGSize(width: boxW, height: boxH))
            let path = UIBezierPath(roundedRect: box, cornerRadius: 8)
            UIColor.black.withAlphaComponent(0.42).setFill()
            path.fill()
            block.draw(
                with: box.insetBy(dx: 8, dy: 8),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: attrs,
                context: nil
            )
        }
    }
}

// MARK: - 落盘

enum ProofArtifactStore {
    static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("ProofArtifacts", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func saveWatermarkedJPEG(_ image: UIImage, id: UUID) throws -> URL {
        let url = directory.appendingPathComponent("proof-\(id.uuidString).jpg")
        guard let data = image.jpegData(compressionQuality: 0.92) else {
            throw NSError(domain: "ProofArtifactStore", code: 1, userInfo: [NSLocalizedDescriptionKey: "JPEG 编码失败"])
        }
        try data.write(to: url, options: .atomic)
        return url
    }

    static func moveLiveMovie(from tempURL: URL, id: UUID) throws -> URL {
        let dest = directory.appendingPathComponent("proof-\(id.uuidString).mov")
        if FileManager.default.fileExists(atPath: dest.path) {
            try FileManager.default.removeItem(at: dest)
        }
        try FileManager.default.moveItem(at: tempURL, to: dest)
        return dest
    }
}

// MARK: - 模拟器占位凭证（无相机，联调结算 / 晋升）

enum SimulatorMilestoneProofFactory {
    private static func randomAntiCode() -> String {
        var s = ""
        let hex = "0123456789ABCDEF"
        for _ in 0..<16 { s.append(hex.randomElement()!) }
        return s
    }

    /// 生成内置占位图、叠水印并落盘，语义与真机 `AntiCheatProofArtifact` 成功路径一致（`token` 含 `sim=1` 便于区分）。
    static func synthesize(displayUserName: String, competitiveScore: Int) throws -> AntiCheatProofArtifact {
        let proofId = UUID()
        let size = CGSize(width: 720, height: 960)
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let base = renderer.image { _ in
            UIColor.systemGray4.setFill()
            UIBezierPath(rect: CGRect(origin: .zero, size: size)).fill()
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 26, weight: .semibold),
                .foregroundColor: UIColor.darkGray,
                .paragraphStyle: paragraph,
            ]
            let text = "模拟器 · 占位凭证\n（非相机采集）" as NSString
            text.draw(in: CGRect(x: 24, y: size.height / 2 - 70, width: size.width - 48, height: 140), withAttributes: attrs)
        }
        let df = ISO8601DateFormatter()
        df.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let lines: [String] = [
            "用户 \(displayUserName)",
            df.string(from: Date()),
            "竞技分 \(competitiveScore)",
            "防伪码 \(randomAntiCode())",
            "Simulator 模拟环境",
        ]
        let watermarked = ProofWatermarkComposer.apply(to: base, lines: lines)
        _ = try ProofArtifactStore.saveWatermarkedJPEG(watermarked, id: proofId)
        return AntiCheatProofArtifact(token: "proof-\(proofId.uuidString)|sim=1", includesLivePhoto: false)
    }
}

// MARK: - 拍摄结果

struct AntiCheatProofArtifact {
    let token: String
    let includesLivePhoto: Bool
}

// MARK: - UIKit 相机（实况 + 仅后置）

@MainActor
final class AntiCheatProofCameraViewController: UIViewController {
    var displayUserName: String = "Life OS 用户"
    var competitiveScore: Int = 0
    var onComplete: ((Result<AntiCheatProofArtifact, Error>) -> Void)?

    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "anticheat.camera.session")
    private var videoInput: AVCaptureDeviceInput?
    private let photoOutput = AVCapturePhotoOutput()
    private let previewLayer = AVCaptureVideoPreviewLayer()
    private var pendingCaptureDelegate: PhotoCaptureSessionDelegate?

    private let hintLabel: UILabel = {
        let l = UILabel()
        l.textColor = .white
        l.font = .systemFont(ofSize: 13, weight: .medium)
        l.numberOfLines = 0
        l.textAlignment = .center
        l.text = "里程碑防伪拍摄 · 仅相机 · 优先实况照片"
        return l
    }()

    private lazy var captureButton: UIButton = {
        let b = UIButton(type: .system)
        b.setTitle("拍摄凭证", for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 18, weight: .bold)
        b.backgroundColor = UIColor.systemGreen
        b.setTitleColor(.white, for: .normal)
        b.layer.cornerRadius = 28
        b.addTarget(self, action: #selector(didTapCapture), for: .touchUpInside)
        return b
    }()

    private lazy var cancelButton: UIButton = {
        let b = UIButton(type: .system)
        b.setTitle("取消", for: .normal)
        b.setTitleColor(.white, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        b.addTarget(self, action: #selector(didTapCancel), for: .touchUpInside)
        return b
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        previewLayer.session = session
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.frame = view.bounds
        view.layer.addSublayer(previewLayer)

        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        captureButton.translatesAutoresizingMaskIntoConstraints = false
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hintLabel)
        view.addSubview(captureButton)
        view.addSubview(cancelButton)

        NSLayoutConstraint.activate([
            hintLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            hintLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            hintLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),

            cancelButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            cancelButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),

            captureButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            captureButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -24),
            captureButton.heightAnchor.constraint(equalToConstant: 56),
            captureButton.widthAnchor.constraint(equalToConstant: min(340, UIScreen.main.bounds.width - 40)),
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        requestAndStartSessionIfNeeded()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        sessionQueue.async { [weak self] in
            self?.session.stopRunning()
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer.frame = view.bounds
    }

    private func requestAndStartSessionIfNeeded() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureAndStartSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    granted ? self?.configureAndStartSession() : self?.finishUnauthorized()
                }
            }
        default:
            finishUnauthorized()
        }
    }

    private func finishUnauthorized() {
        let err = NSError(
            domain: "AntiCheatCamera",
            code: 2,
            userInfo: [NSLocalizedDescriptionKey: "未获得相机权限，无法拍摄防伪凭证"]
        )
        onComplete?(.failure(err))
    }

    private func configureAndStartSession() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .photo

            self.session.inputs.forEach { self.session.removeInput($0) }
            self.session.outputs.forEach { self.session.removeOutput($0) }

            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                  let input = try? AVCaptureDeviceInput(device: device),
                  self.session.canAddInput(input) else {
                self.session.commitConfiguration()
                DispatchQueue.main.async {
                    let err = NSError(
                        domain: "AntiCheatCamera",
                        code: 3,
                        userInfo: [NSLocalizedDescriptionKey: "无法访问相机（模拟器或不支持设备）"]
                    )
                    self.onComplete?(.failure(err))
                }
                return
            }
            self.session.addInput(input)
            self.videoInput = input

            guard self.session.canAddOutput(self.photoOutput) else {
                self.session.commitConfiguration()
                DispatchQueue.main.async {
                    let err = NSError(domain: "AntiCheatCamera", code: 4, userInfo: [NSLocalizedDescriptionKey: "无法配置照片输出"])
                    self.onComplete?(.failure(err))
                }
                return
            }
            self.session.addOutput(self.photoOutput)
            self.photoOutput.isHighResolutionCaptureEnabled = true
            if self.photoOutput.isLivePhotoCaptureSupported {
                self.photoOutput.isLivePhotoCaptureEnabled = true
            }

            self.session.commitConfiguration()

            self.session.startRunning()
        }
    }

    @objc private func didTapCancel() {
        let err = NSError(domain: "AntiCheatCamera", code: 0, userInfo: [NSLocalizedDescriptionKey: "用户取消"])
        onComplete?(.failure(err))
    }

    @objc private func didTapCapture() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            let settings = AVCapturePhotoSettings()
            let supportsLive = self.photoOutput.isLivePhotoCaptureSupported && self.photoOutput.isLivePhotoCaptureEnabled
            let liveURL: URL? = supportsLive
                ? FileManager.default.temporaryDirectory.appendingPathComponent("live-\(UUID().uuidString).mov")
                : nil
            if let liveURL {
                settings.livePhotoMovieFileURL = liveURL
            }
            let del = PhotoCaptureSessionDelegate(
                displayUserName: self.displayUserName,
                competitiveScore: self.competitiveScore,
                expectsLiveCompanionMovie: supportsLive,
                liveMovieOutputURL: liveURL
            ) { [weak self] result in
                DispatchQueue.main.async {
                    self?.pendingCaptureDelegate = nil
                    self?.onComplete?(result)
                }
            }
            self.pendingCaptureDelegate = del
            self.photoOutput.capturePhoto(with: settings, delegate: del)
        }
    }
}

// MARK: - Photo delegate

private final class PhotoCaptureSessionDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let displayUserName: String
    private let competitiveScore: Int
    private let expectsLiveCompanionMovie: Bool
    private let liveMovieOutputURL: URL?
    private let completion: (Result<AntiCheatProofArtifact, Error>) -> Void

    private let lock = NSLock()
    private var photoFinished = false
    private var photoProcessError: Error?
    private var capturedPhoto: AVCapturePhoto?
    private var liveFinished = false
    private var liveMovieFileURL: URL?
    private var liveFinishError: Error?
    private var finished = false

    init(
        displayUserName: String,
        competitiveScore: Int,
        expectsLiveCompanionMovie: Bool,
        liveMovieOutputURL: URL?,
        completion: @escaping (Result<AntiCheatProofArtifact, Error>) -> Void
    ) {
        self.displayUserName = displayUserName
        self.competitiveScore = competitiveScore
        self.expectsLiveCompanionMovie = expectsLiveCompanionMovie
        self.liveMovieOutputURL = liveMovieOutputURL
        self.completion = completion
        super.init()
        if expectsLiveCompanionMovie {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { [weak self] in
                self?.noteLiveTimedOutIfNeeded()
            }
        }
    }

    private func noteLiveTimedOutIfNeeded() {
        lock.lock()
        if !liveFinished {
            liveFinished = true
            liveFinishError = nil
            liveMovieFileURL = nil
        }
        lock.unlock()
        attemptFinalizePipeline()
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        lock.lock()
        photoFinished = true
        photoProcessError = error
        capturedPhoto = photo
        lock.unlock()
        attemptFinalizePipeline()
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingLivePhotoToMovieFileAt outputFileURL: URL,
        resolvedSettings: AVCaptureResolvedPhotoSettings,
        error: Error?
    ) {
        lock.lock()
        liveFinished = true
        liveFinishError = error
        liveMovieFileURL = outputFileURL
        lock.unlock()
        attemptFinalizePipeline()
    }

    private func attemptFinalizePipeline() {
        lock.lock()
        guard photoFinished else {
            lock.unlock()
            return
        }
        if let err = photoProcessError {
            lock.unlock()
            finishOnce(.failure(err))
            return
        }
        guard let photo = capturedPhoto else {
            lock.unlock()
            finishOnce(.failure(NSError(domain: "AntiCheatCamera", code: 5, userInfo: [NSLocalizedDescriptionKey: "无法读取照片对象"])))
            return
        }
        if expectsLiveCompanionMovie && !liveFinished {
            lock.unlock()
            return
        }
        let expectsLiveFlag = expectsLiveCompanionMovie
        let liveErr = liveFinishError
        let mergedLiveURL = liveMovieFileURL ?? liveMovieOutputURL
        lock.unlock()

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.processPhotoPayload(photo, expectsLiveCompanionMovie: expectsLiveFlag, liveFinishError: liveErr, mergedLiveURL: mergedLiveURL)
        }
    }

    private func finishOnce(_ result: Result<AntiCheatProofArtifact, Error>) {
        lock.lock()
        guard !finished else {
            lock.unlock()
            return
        }
        finished = true
        lock.unlock()
        completion(result)
    }

    private func processPhotoPayload(
        _ photo: AVCapturePhoto,
        expectsLiveCompanionMovie: Bool,
        liveFinishError: Error?,
        mergedLiveURL: URL?
    ) {
        guard let rawData = photo.fileDataRepresentation() else {
            finishOnce(.failure(NSError(domain: "AntiCheatCamera", code: 5, userInfo: [NSLocalizedDescriptionKey: "无法读取照片数据"])))
            return
        }

        if !ProofAntiCheatExifGate.passesCameraHardwareHeuristic(jpegData: rawData) {
            finishOnce(
                .failure(
                    NSError(
                        domain: "AntiCheatExif",
                        code: 10,
                        userInfo: [NSLocalizedDescriptionKey: "检测到图片缺少相机光学链元数据"]
                    )
                )
            )
            return
        }

        guard let ui = UIImage(data: rawData) else {
            finishOnce(.failure(NSError(domain: "AntiCheatCamera", code: 6, userInfo: [NSLocalizedDescriptionKey: "解码照片失败"])))
            return
        }

        let antiCode = Self.randomAntiCode()
        let df = ISO8601DateFormatter()
        df.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        let lines: [String] = [
            "用户 \(displayUserName)",
            df.string(from: Date()),
            "竞技分 \(competitiveScore)",
            "防伪码 \(antiCode)",
        ]

        let watermarked = ProofWatermarkComposer.apply(to: ui, lines: lines)
        let proofId = UUID()

        var liveMoved = false
        if expectsLiveCompanionMovie, liveFinishError == nil {
            if let src = mergedLiveURL, FileManager.default.fileExists(atPath: src.path) {
                do {
                    _ = try ProofArtifactStore.moveLiveMovie(from: src, id: proofId)
                    liveMoved = true
                } catch {
                    try? FileManager.default.removeItem(at: src)
                }
            }
        }

        do {
            _ = try ProofArtifactStore.saveWatermarkedJPEG(watermarked, id: proofId)
        } catch {
            finishOnce(.failure(error))
            return
        }

        let token = liveMoved ? "proof-\(proofId.uuidString)|live=1" : "proof-\(proofId.uuidString)|live=0"
        finishOnce(.success(AntiCheatProofArtifact(token: token, includesLivePhoto: liveMoved)))
    }

    private static func randomAntiCode() -> String {
        var s = ""
        let hex = "0123456789ABCDEF"
        for _ in 0..<16 {
            s.append(hex.randomElement()!)
        }
        return s
    }
}

// MARK: - SwiftUI 包装

struct AntiCheatProofCameraPresenter: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    var displayUserName: String
    var competitiveScore: Int
    var onCaptured: (Result<AntiCheatProofArtifact, Error>) -> Void

    func makeUIViewController(context: Context) -> AntiCheatProofCameraViewController {
        let vc = AntiCheatProofCameraViewController()
        vc.displayUserName = displayUserName
        vc.competitiveScore = competitiveScore
        vc.modalPresentationStyle = .fullScreen
        vc.onComplete = { result in
            isPresented = false
            onCaptured(result)
        }
        return vc
    }

    func updateUIViewController(_ uiViewController: AntiCheatProofCameraViewController, context: Context) {
        uiViewController.displayUserName = displayUserName
        uiViewController.competitiveScore = competitiveScore
    }
}

/// 共用：打开防伪相机 Sheet + EXIF 失败弹窗封装。
struct AntiCheatProofCaptureControls: View {
    let scale: CGFloat
    @Binding var proofUploaded: Bool
    /// 写入服务端/本地证书的 token（含水印存档 id）
    @Binding var proofToken: String
    var competitiveScore: Int
    @AppStorage("user_display_name_v1") private var displayName: String = "Life OS 用户"

    /// 占位框上的主文案。
    let idleTitle: String
    let doneTitle: String

    @State private var showCamera = false
    @State private var showingExifWarning = false
    @State private var genericCaptureAlert = false
    @State private var genericCaptureMessage = ""
    #if targetEnvironment(simulator)
    @State private var showSimulatorProofNotice = false
    #endif

    /// 凭证拍摄区高度：约 **屏幕高度 1/3** 起算，上限约 **38%**，避免过矮或过满屏（凭证上传 / 荣誉等共用）。
    private var proofCaptureTapAreaHeight: CGFloat {
        let screenH = UIScreen.main.bounds.height
        let lowerBound = max(screenH * (1.0 / 3.0), 168 * scale)
        let upperBound = screenH * 0.38
        return min(lowerBound, upperBound)
    }

    private var proofCaptureHeroIconSize: CGFloat {
        proofCaptureTapAreaHeight >= 220 * scale ? 34 * scale : 28 * scale
    }

    var body: some View {
        VStack(spacing: 10 * scale) {
            Button {
                genericCaptureAlert = false
                showingExifWarning = false
                #if targetEnvironment(simulator)
                showSimulatorProofNotice = true
                #else
                showCamera = true
                #endif
            } label: {
                RoundedRectangle(cornerRadius: 14 * scale)
                    .fill(Color.white.opacity(0.94))
                    .frame(height: proofCaptureTapAreaHeight)
                    .overlay {
                        VStack(spacing: 8 * scale) {
                            Spacer(minLength: 0)
                            Image(systemName: proofUploaded ? "checkmark.seal.fill" : "camera.fill")
                                .font(.system(size: proofCaptureHeroIconSize, weight: .bold))
                                .foregroundStyle(proofUploaded ? Color.green : Color(red: 0.2, green: 0.45, blue: 0.85))
                            Text(proofUploaded ? doneTitle : idleTitle)
                                .font(.system(size: 16 * scale, weight: .bold))
                                .multilineTextAlignment(.center)
                                .foregroundStyle(Color.primary)
                            Text("仅用相机实拍 · 自动水印 · 实况优先 · 谢绝相册导入")
                                .font(.system(size: 12 * scale, weight: .medium))
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 16 * scale)
                        .padding(.vertical, 14 * scale)
                    }
            }
            .buttonStyle(.plain)

            if proofUploaded {
                Text("防伪凭证编码：\(proofToken)")
                    .font(.system(size: 11 * scale, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity)
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            AntiCheatProofCameraPresenter(
                isPresented: $showCamera,
                displayUserName: displayName,
                competitiveScore: competitiveScore,
                onCaptured: { result in
                    switch result {
                    case .success(let artifact):
                        proofUploaded = true
                        proofToken = artifact.token
                    case .failure(let err as NSError):
                        if err.domain == "AntiCheatCamera", err.code == 0 { return }
                        if err.domain == "AntiCheatExif", err.code == 10 {
                            showingExifWarning = true
                            return
                        }
                        genericCaptureMessage = err.localizedDescription
                        genericCaptureAlert = true
                    case .failure(let err):
                        genericCaptureMessage = err.localizedDescription
                        genericCaptureAlert = true
                    }
                }
            )
        }
        .alert("图片异常", isPresented: $showingExifWarning) {
            Button("我知道了", role: .cancel) {}
        } message: {
            Text("检测到图片异常，请拍摄真实照片（缺少相机机型/镜头等 EXIF）。")
        }
        .alert("拍摄未完成", isPresented: $genericCaptureAlert) {
            Button("好的", role: .cancel) {}
        } message: {
            Text(genericCaptureMessage)
        }
        #if targetEnvironment(simulator)
        .alert("模拟器环境", isPresented: $showSimulatorProofNotice) {
            Button("好的") { confirmSimulatorStubProof() }
        } message: {
            Text("检测到运行环境为模拟器，已自动生成模拟凭证")
        }
        #endif
    }

    #if targetEnvironment(simulator)
    private func confirmSimulatorStubProof() {
        do {
            let artifact = try SimulatorMilestoneProofFactory.synthesize(
                displayUserName: displayName,
                competitiveScore: competitiveScore
            )
            proofUploaded = true
            proofToken = artifact.token
        } catch {
            genericCaptureMessage = error.localizedDescription
            genericCaptureAlert = true
        }
    }
    #endif
}
