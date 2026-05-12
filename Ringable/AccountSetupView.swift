import SwiftUI

struct AccountSetupView: View {
    @State private var name = ""
    @State private var phone = ""

    let isLoading: Bool
    let onCreate: (String, String) -> Void

    private var canCreate: Bool {
        phone.contains(where: \.isNumber)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Account") {
                    TextField("Name", text: $name)
                        .textContentType(.name)

                    TextField("Phone number", text: $phone)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                }

                Section {
                    Button {
                        onCreate(name, phone)
                    } label: {
                        HStack {
                            Text(isLoading ? "Creating..." : "Create Account")
                            Spacer()
                            Image(systemName: "arrow.right.circle.fill")
                        }
                    }
                    .disabled(!canCreate || isLoading)
                }
            }
            .navigationTitle("Ringable")
        }
    }
}

#Preview {
    AccountSetupView(isLoading: false) { _, _ in }
}
