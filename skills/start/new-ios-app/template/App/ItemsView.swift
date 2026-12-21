import SwiftData
import SwiftUI
import __APP_NAME__Kit

struct ItemsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Item.createdAt, order: .reverse) private var items: [Item]
    @State private var isAdding = false

    var body: some View {
        NavigationStack {
            Group {
                if items.isEmpty {
                    ContentUnavailableView {
                        Label("No Items", systemImage: AppTab.items.symbol)
                    } description: {
                        Text("Add your first item to get started.")
                    } actions: {
                        Button("Add Item") { isAdding = true }
                            .buttonStyle(.glassProminent)
                            .controlSize(.large)
                            .accessibilityIdentifier("items.empty.add")
                    }
                } else {
                    List {
                        ForEach(items) { item in
                            ItemRow(item: item)
                        }
                        .onDelete(perform: delete)
                    }
                    .accessibilityIdentifier("items.list")
                }
            }
            .navigationTitle(AppTab.items.title)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Item", systemImage: "plus") { isAdding = true }
                        .accessibilityIdentifier("items.add")
                }
            }
            .sheet(isPresented: $isAdding) {
                ItemEditor()
            }
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets { context.delete(items[index]) }
    }
}

private struct ItemRow: View {
    @Bindable var item: Item

    var body: some View {
        Button {
            item.isDone.toggle()
        } label: {
            Label {
                Text(item.title)
                    .strikethrough(item.isDone)
                    // Color.primary, not .primary: inside a Button, .primary resolves to the tint.
                    .foregroundStyle(item.isDone ? Color.secondary : Color.primary)
            } icon: {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.isDone ? Palette.accent : .secondary)
            }
        }
        .sensoryFeedback(.success, trigger: item.isDone) { _, done in done }
        .accessibilityIdentifier("item.\(item.title)")
        .accessibilityValue(item.isDone ? "Done" : "Not done")
    }
}

/// A sheet with one field. Save stays off until the title has text.
struct ItemEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                    .focused($focused)
                    .submitLabel(.done)
                    .onSubmit(save)
                    .accessibilityIdentifier("editor.title")
            }
            .navigationTitle("New Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                        .accessibilityIdentifier("editor.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(ItemTitle.clean(title) == nil)
                        .accessibilityIdentifier("editor.save")
                }
            }
            .onAppear { focused = true }
        }
        .presentationDetents([.medium, .large])
    }

    private func save() {
        guard let clean = ItemTitle.clean(title) else { return }
        context.insert(Item(title: clean))
        dismiss()
    }
}
