import SwiftUI
import SwiftData

struct AddPersonSheet: View {
    @Environment(\.modelContext) private var context
    
    var onCreated: (PersonNode) -> Void
    var onCancel: () -> Void
    
    @State private var name = ""
    @State private var role = ""
    @State private var whereMet = ""
    @State private var tag = ""
    
    private let accent = Color(red: 0.85, green: 0.65, blue: 0.13)
    private let dark   = Color(red: 0.48, green: 0.08, blue: 0.08)
    
    var body: some View {
        ZStack {
            Color(red: 0.96, green: 0.93, blue: 0.86).ignoresSafeArea()
            
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 4) {
                        HStack {
                            Spacer()
                            Button { onCancel() } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.gray)
                            }
                        }
                        
                        Text("Add New Person")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(dark)
                        Text("Create a new node with personal details")
                            .font(.system(size: 13))
                            .foregroundColor(accent)
                    }
                    .padding(20)
                    .padding(.bottom, 4)
                    
                    Divider()
                    
                    // Fields
                    VStack(spacing: 16) {
                        field(label: "Name *", placeholder: "Full name", text: $name)
                        field(label: "Role / Position (Optional)", placeholder: "e.g., CEO, Designer, Friend", text: $role)
                        field(label: "Where We Met (Optional)", placeholder: "e.g., Conference 2025, Online", text: $whereMet)
                        field(label: "Short Tag (Optional)", placeholder: "Quick identifier", text: $tag)
                    }
                    .padding(20)
                    
                    // Buttons
                    HStack(spacing: 12) {
                        Button("Cancel") { onCancel() }
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(dark)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(dark, lineWidth: 1))
                        
                        Button("Create") {
                            let person = PersonNode(
                                name: name.trimmingCharacters(in: .whitespaces),
                                role: role, whereMet: whereMet, tag: tag,
                                x: Double.random(in: 80...260),
                                y: Double.random(in: 150...500)
                            )
                            context.insert(person)
                            try? context.save()
                            onCreated(person)
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(name.trimmingCharacters(in: .whitespaces).isEmpty ? accent.opacity(0.4) : accent)
                        )
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    .padding(20)
                }
            }
            .background(Color(red: 0.96, green: 0.93, blue: 0.86))
            .cornerRadius(20)
            .padding(.horizontal, 20)
        }
    }
    
    private func field(label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(dark)
            TextField(placeholder, text: text)
                .font(.system(size: 15))
                .padding(10)
                .background(Color.white)
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(UIColor.separator), lineWidth: 1))
        }
    }
}
