import Foundation

enum RatingChoice: String, Codable, CaseIterable, Identifiable {
    case like
    case dislike

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .like: return "👍"
        case .dislike: return "👎"
        }
    }

    var title: String {
        switch self {
        case .like: return "Gostei"
        case .dislike: return "Não gostei"
        }
    }

    var displayLabel: String {
        "\(emoji) \(title)"
    }
}

struct UserRatingRecord: Identifiable, Equatable {
    let id: String
    let userId: String
    let userEmail: String
    let type: RatingChoice
    let createdAt: Date
    let updatedAt: Date
}

struct AdminDashboardStats: Equatable {
    var totalUsersCount: Int = 0
    var likesCount: Int = 0
    var dislikesCount: Int = 0
    var totalRatingsCount: Int = 0
    var approvalPercentage: Double = 0.0
    var recentRatings: [UserRatingRecord] = []
}

struct UserRatingRow: Codable {
    let id: UUID
    let userId: UUID
    let rating: String
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case rating
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct UserRatingUpsertPayload: Encodable {
    let userId: UUID
    let rating: String

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case rating
    }
}

struct AdminSummaryResponse: Decodable {
    let totalUsers: Int
    let likesCount: Int
    let dislikesCount: Int
    let totalRatings: Int
    let approvalPercentage: Double

    enum CodingKeys: String, CodingKey {
        case totalUsers = "total_users"
        case likesCount = "likes_count"
        case dislikesCount = "dislikes_count"
        case totalRatings = "total_ratings"
        case approvalPercentage = "approval_percentage"
    }
}

struct AdminRatingHistoryRow: Decodable {
    let id: UUID
    let userId: UUID
    let userEmail: String
    let rating: String
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case userEmail = "user_email"
        case rating
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

enum AuthInputValidator {
    static func isValidEmail(_ raw: String) -> Bool {
        let email = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let pattern = #"^[A-Z0-9a-z._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,64}$"#
        return email.range(of: pattern, options: .regularExpression) != nil
    }

    static func validatePassword(_ password: String) -> String? {
        if password.count < 8 {
            return "A senha deve ter pelo menos 8 caracteres."
        }
        let hasLetter = password.rangeOfCharacter(from: .letters) != nil
        let hasDigit = password.rangeOfCharacter(from: .decimalDigits) != nil
        if !hasLetter || !hasDigit {
            return "A senha deve conter pelo menos uma letra e um número."
        }
        return nil
    }
}
