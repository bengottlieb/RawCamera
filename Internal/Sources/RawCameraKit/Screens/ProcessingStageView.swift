import SwiftUI

/// Steps the shader through the processing pipeline, e.g. "4/7 Demosaic".
struct ProcessingStageView: View {
	@Binding var stage: ProcessingStage

	var body: some View {
		Stepper(value: $stage.number, in: ProcessingStage.numbers) {
			Text("\(stage.rawValue)/\(ProcessingStage.numbers.upperBound) \(stage.title)")
				.font(.callout.monospacedDigit())
				.foregroundStyle(.white)
		}
		.padding(.horizontal)
		.padding(.vertical, 6)
		.background(.black.opacity(0.5), in: .capsule)
		.accessibilityLabel("Processing stage")
		.accessibilityValue("\(stage.rawValue) of \(ProcessingStage.numbers.upperBound), \(stage.title)")
	}
}
