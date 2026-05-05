//
//  AddCourtSheet.swift
//  Social Volcano
//
//  Created by Daniel on 4/24/26.
//


import SwiftUI
import SwiftData

struct AddCourtSheet: View {
    @Environment(\.modelContext) private var context
    
    var onCreated: (Court) -> Void
    var onCancel: () -> Void
    
    @State private var name = ""
    @State private var type: CourtType = .custom
    @State private var courtColor: CourtColor = .gold
    
    private let accent = Color(red: 0.85, green: 0.65, blue: 0.13)
    private let dark   = Color(red: 0.48, green: 0.08, blue: 0.08)
    
    var body: some View {
        ZStack {
            Color(red: 0.96, green: 0.93, blue: 0.86).ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                ScrollView {
                    HStack {
                        Text("Create a New Court")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(dark)
                        Spacer()
                        Button { onCancel() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.gray)
                        }
                    }
                    .padding(20)
                    
                    Divider()
                    
                    VStack(alignment: .leading, spacing: 16) {
                        // Court Name
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Court Name *")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(dark)
                            TextField("e.g., work", text: $name)
                                .font(.system(size: 15))
                                .padding(10)
                                .background(Color.white)
                                .cornerRadius(8)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(UIColor.separator), lineWidth: 1))
                        }
                        
                        // Court Type
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Court Type")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(dark)
                            Menu {
                                ForEach(CourtType.allCases, id: \.self) { t in
                                    Button(t.rawValue) { type = t }
                                }
                            } label: {
                                HStack {
                                    Text(type.rawValue)
                                        .font(.system(size: 15))
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 13))
                                        .foregroundColor(.gray)
                                }
                                .padding(10)
                                .background(Color.white)
                                .cornerRadius(8)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(UIColor.separator), lineWidth: 1))
                            }
                            if type == .workStructure {
                                Text("Hierarchy mode will be suggested for work structures")
                                    .font(.caption)
                                    .foregroundColor(accent)
                            }
                        }
                        
                        // Court Color
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Court Color")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(dark)
                            Menu {
                                ForEach(CourtColor.allCases, id: \.self) { c in
                                    Button(c.rawValue) { courtColor = c }
                                }
                            } label: {
                                HStack {
                                    Circle().fill(courtColor.color).frame(width: 14, height: 14)
                                    Text(courtColor.rawValue)
                                        .font(.system(size: 15))
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 13))
                                        .foregroundColor(.gray)
                                }
                                .padding(10)
                                .background(Color.white)
                                .cornerRadius(8)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(UIColor.separator), lineWidth: 1))
                            }
                        }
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
                        
                        Button("Create Court") {
                            let court = Court(
                                name: name.trimmingCharacters(in: .whitespaces),
                                type: type, courtColor: courtColor,
                                x: Double.random(in: 100...220),
                                y: Double.random(in: 180...400),
                                radius: 120
                            )
                            context.insert(court)
                            try? context.save()
                            onCreated(court)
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
            .padding(.horizontal, 16)
        }
    }
}
