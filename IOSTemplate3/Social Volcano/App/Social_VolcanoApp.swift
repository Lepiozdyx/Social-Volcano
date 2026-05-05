import SwiftUI
import SwiftData

struct Social_VolcanoApp: View {
    var body: some View {
        LoadingScreen()
            .preferredColorScheme(.light)
            .modelContainer(for: [
                PersonNode.self,
                Court.self,
                Connection.self,
            ])
    }
}
