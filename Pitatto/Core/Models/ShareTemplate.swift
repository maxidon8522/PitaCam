import Foundation

enum ShareTemplate: String, CaseIterable, Identifiable {
    case photo = "Photo"
    case scoreCard = "Score Card"

    var id: String {
        rawValue
    }
}
