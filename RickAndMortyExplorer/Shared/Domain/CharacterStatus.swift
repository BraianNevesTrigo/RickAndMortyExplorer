import Foundation

enum CharacterStatus: CaseIterable, Hashable, Sendable {
    case alive
    case dead
    case unknown
}

enum CharacterGender: CaseIterable, Hashable, Sendable {
    case female
    case male
    case genderless
    case unknown
}
