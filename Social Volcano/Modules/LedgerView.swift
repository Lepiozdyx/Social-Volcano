import SwiftUI
import SwiftData

struct LedgerView: View {
    @Environment(\.modelContext) private var context
    @Query private var people: [PersonNode]
    @Query private var courts: [Court]
    
    var onClose: () -> Void
    
    private let accent = Color(red: 0.85, green: 0.65, blue: 0.13)
    private let dark   = Color(red: 0.48, green: 0.08, blue: 0.08)
    private let bg     = Color(red: 0.96, green: 0.93, blue: 0.86)
    
    // Group people by court
    private var grouped: [(court: Court?, people: [PersonNode])] {
        var result: [(Court?, [PersonNode])] = []
        for court in courts.sorted(by: { $0.name < $1.name }) {
            let members = people.filter { $0.courtIDs.contains(court.id.uuidString) }
            if !members.isEmpty {
                result.append((court, members))
            }
        }
        // Unassigned
        let assigned = Set(people.flatMap { $0.courtIDs })
        let unassigned = people.filter { p in !courts.contains(where: { $0.id.uuidString == p.courtIDs.first }) && p.courtIDs.isEmpty }
        if !unassigned.isEmpty {
            result.append((nil, unassigned))
        }
        return result
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            Color.black.opacity(0.4).ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(accent).frame(width: 36, height: 36)
                        Image(systemName: "list.bullet.rectangle")
                            .font(.system(size: 16))
                            .foregroundColor(.white)
                    }
                    Text("The Ledger")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button { onClose() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white.opacity(0.7))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .background(dark)
                
                // Body
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        ForEach(grouped, id: \.court?.id) { group in
                            courtGroup(group)
                        }
                        
                        if people.isEmpty {
                            VStack(spacing: 8) {
                                Image(systemName: "person.3.fill")
                                    .font(.system(size: 40))
                                    .foregroundColor(accent.opacity(0.5))
                                Text("No people yet")
                                    .font(.system(size: 16))
                                    .foregroundColor(.gray)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 60)
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 40)
                }
                .background(bg)
            }
            .cornerRadius(20)
            .padding(.horizontal, 0)
            .padding(.top, 60)
        }
    }
    
    private func courtGroup(_ group: (court: Court?, people: [PersonNode])) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Group header
            HStack(spacing: 8) {
                Circle()
                    .fill(group.court?.courtColor.color ?? Color.gray)
                    .frame(width: 10, height: 10)
                Text(group.court?.name ?? "Unassigned")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(dark)
                Text("(\(group.people.count))")
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
                if let court = group.court {
                    Text(court.type.rawValue)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(dark.opacity(0.7))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(dark.opacity(0.3), lineWidth: 1)
                        )
                }
                Spacer()
            }
            
            Divider().background(accent)
            
            // People cards
            ForEach(group.people) { person in
                personCard(person)
            }
        }
    }
    
    private func personCard(_ person: PersonNode) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "crown.fill")
                    .font(.system(size: 12))
                    .foregroundColor(accent)
                Circle().fill(.black).frame(width: 8, height: 8)
                Text(person.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.black)
                Spacer()

                Button {
                    context.delete(person)
                    try? context.save()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 15))
                        .foregroundColor(dark)
                }
            }
            
            if !person.role.isEmpty {
                Text("Role: \(person.role)")
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
            }
            if !person.whereMet.isEmpty {
                Text("Met: \(person.whereMet)")
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
            }
            if person.notes.isEmpty {
                Text("No notes yet")
                    .font(.system(size: 12))
                    .foregroundColor(accent.opacity(0.7))
                    .italic()
            } else {
                Text(person.notes)
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
            }
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}
