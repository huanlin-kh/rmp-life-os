import SwiftUI

struct ClientAuthenticationGateView<Content: View>: View {
    @ObservedObject var controller: ClientAuthLifecycleController
    @ViewBuilder let content: () -> Content
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        switch controller.state {
        case .authenticated:
            content()
                .overlay(alignment: .topTrailing) {
                    Button("退出登录") {
                        Task { await controller.signOut() }
                    }
                    .buttonStyle(.bordered)
                    .padding()
                    .accessibilityIdentifier("client-auth-sign-out")
                }
        case .idle, .restoring, .authenticating:
            ProgressView("正在恢复安全会话…")
                .accessibilityIdentifier("client-auth-restoring")
        case .unauthenticated:
            authenticationForm
        case .failClosed:
            VStack(spacing: 16) {
                ContentUnavailableView(
                    "安全会话不可用",
                    systemImage: "lock.trianglebadge.exclamationmark",
                    description: Text("请重新登录后再试。")
                )
                Button("重试") {
                    Task { await controller.restoreClientAuthSession() }
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("client-auth-retry")
            }
            .accessibilityIdentifier("client-auth-fail-closed")
        case .suspended:
            Color.clear
                .accessibilityHidden(true)
        }
    }

    private var authenticationForm: some View {
        Form {
            Section("安全登录") {
                TextField("邮箱", text: $email)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("client-auth-email")
                SecureField("密码", text: $password)
                    .textContentType(.password)
                    .accessibilityIdentifier("client-auth-password")
                Button("登录") {
                    let submittedEmail = email
                    let submittedPassword = password
                    password = ""
                    Task {
                        await controller.signIn(email: submittedEmail, password: submittedPassword)
                    }
                }
                .disabled(email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty)
                .accessibilityIdentifier("client-auth-submit")
            }
        }
        .accessibilityIdentifier("client-auth-required")
    }
}
