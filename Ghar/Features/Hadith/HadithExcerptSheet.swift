import SwiftUI

extension ProphetStory.HadithRef: Identifiable {
    var id: String { "\(collection)-\(section)-\(number)" }
}

struct HadithExcerptSheet: View {
    let ref: ProphetStory.HadithRef

    var body: some View {
        NavigationStack {
            if let collection = HadithCollection.all.first(where: { $0.id == ref.collection }) {
                HadithReaderView(
                    collection: collection,
                    section: HadithSectionInfo(
                        number: ref.section,
                        name: collection.localizedName,
                        firstNumber: 0,
                        lastNumber: 0
                    ),
                    scrollTarget: Double(ref.number)
                )
            }
        }
        .presentationDragIndicator(.visible)
    }
}
