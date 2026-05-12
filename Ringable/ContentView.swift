import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var store = FriendsStore()
    @State private var isShowingAddFriend = false

    var body: some View {
        Group {
            if store.account == nil {
                AccountSetupView(isLoading: store.isLoading) { name, phone in
                    Task {
                        await store.createAccount(name: name, phone: phone)
                    }
                }
            } else {
                NavigationStack {
                    List {
                        Section {
                            selfStatusCard
                                .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
                                .listRowBackground(Color.clear)
                        }

                        Section("Friends") {
                            if store.friends.isEmpty {
                                ContentUnavailableView(
                                    "No Friends Yet",
                                    systemImage: "person.crop.circle.badge.plus",
                                    description: Text("Add someone by phone number to see them here.")
                                )
                            } else {
                                ForEach(store.friends) { friend in
                                    FriendRow(friend: friend)
                                }
                                .onDelete(perform: store.removeFriend)
                            }
                        }
                    }
                    .overlay {
                        if store.isLoading {
                            ProgressView()
                                .padding()
                                .background(.regularMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                    }
                    .listStyle(.insetGrouped)
                    .navigationTitle("Ringable")
                    .toolbar {
                        ToolbarItemGroup(placement: .topBarLeading) {
                            Button {
                                store.signOut()
                            } label: {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                            }
                            .accessibilityLabel("Sign out")
                        }

                        ToolbarItemGroup(placement: .topBarTrailing) {
                            Button {
                                Task {
                                    await store.refresh()
                                }
                            } label: {
                                Image(systemName: "arrow.clockwise")
                            }
                            .accessibilityLabel("Refresh")

                            Button {
                                isShowingAddFriend = true
                            } label: {
                                Image(systemName: "person.badge.plus")
                            }
                            .accessibilityLabel("Add friend")
                        }
                    }
                    .sheet(isPresented: $isShowingAddFriend) {
                        AddFriendView { name, phoneNumber in
                            Task {
                                await store.addFriend(name: name, phoneNumber: phoneNumber)
                            }
                        }
                    }
                }
            }
        }
        .alert("Ringable", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    private var selfStatusCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(store.isUserAvailable ? Color.green.opacity(0.18) : Color.gray.opacity(0.18))
                        .frame(width: 52, height: 52)

                    Image(systemName: store.isUserAvailable ? "phone.fill" : "moon.fill")
                        .foregroundStyle(store.isUserAvailable ? .green : .secondary)
                        .font(.title2)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(store.account?.name ?? "Your status")
                        .font(.headline)
                    Text("\(store.account?.phone ?? "") \(store.isUserAvailable ? "is available for calls" : "is unavailable right now")")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                }

                Spacer()
            }

            Picker("Your status", selection: Binding(
                get: { store.isUserAvailable },
                set: { isAvailable in
                    Task {
                        await store.setUserAvailability(isAvailable)
                    }
                }
            )) {
                Text("Available").tag(true)
                Text("Unavailable").tag(false)
            }
            .pickerStyle(.segmented)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct FriendRow: View {
    let friend: Friend

    var body: some View {
        HStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                Circle()
                    .fill(Color.accentColor.opacity(0.16))
                    .frame(width: 48, height: 48)

                Text(friend.initials)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.accentColor)

                Circle()
                    .fill(friend.isAvailable ? Color.green : Color.gray)
                    .frame(width: 13, height: 13)
                    .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 2))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(friend.name)
                    .font(.headline)
                    .lineLimit(1)

                Text(friend.phoneNumber)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 10)

            Text(friend.isAvailable ? "Available" : "Unavailable")
                .font(.caption.weight(.semibold))
                .foregroundStyle(friend.isAvailable ? .green : .secondary)
                .lineLimit(1)

            Button {
                call(friend.phoneNumber)
            } label: {
                Image(systemName: "phone.fill")
                    .font(.headline)
                    .frame(width: 38, height: 38)
            }
            .buttonStyle(.borderedProminent)
            .clipShape(Circle())
            .disabled(!friend.isAvailable || friend.phoneNumber.isEmpty)
            .accessibilityLabel("Call \(friend.name)")
        }
        .padding(.vertical, 6)
    }

    private func call(_ phoneNumber: String) {
        guard let url = URL(string: "tel://\(phoneNumber)") else {
            return
        }

        UIApplication.shared.open(url)
    }
}

#Preview {
    ContentView()
}
