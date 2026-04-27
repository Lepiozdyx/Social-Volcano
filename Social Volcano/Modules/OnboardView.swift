import SwiftUI
import Observation

@Observable
class OnboardViewModel {
    var state: OnboardState = .first
}

struct OnboardView: View {
    var onEnd: () -> Void
    @State private var viewModel = OnboardViewModel()
    var isSE: Bool { UIScreen.isIphoneSEClassic }

    var body: some View {
        VStack {
//            HStack {
//                Spacer()
//                Button(action: { onEnd() }) {
//                    Text("Skip")
//                        .foregroundColor(.orange)
//                }
//            }
//            .padding(.horizontal, 20.fitW)
//            .padding(.top, 55.fitH)

//            if isSE {
//                Image(viewModel.state.rawValue)
//                    .resizable()
//                    .scaledToFit()
//                    .padding()
//                    .padding(.top)
//            } else {
            Spacer()
                Image(viewModel.state.rawValue)
                    .resizable()
                    .scaledToFit()
                    .padding()

//            }

            Button(action: {
                switch viewModel.state {
                case .first:
                    viewModel.state = .second
                case .second:
                    viewModel.state = .third
                case .third:
                    viewModel.state = .fourth
                case .fourth:
                    viewModel.state = .fifth
                case .fifth:
                    onEnd()
                }
            }) {
                if viewModel.state != .fifth {
                    Image(.continueBtn)
                        .resizable().scaledToFit().padding(.horizontal, 70.fitW)
                } else {
                    Image(.enterBtn)
                        .resizable().scaledToFit().padding(.horizontal, 70.fitW)
                }
            }
            .padding(.bottom, 20.fitH)
            Spacer()
        }
        .bg()
    }
}

enum OnboardState: String, CaseIterable {
    case first, second, third, fourth, fifth
}
