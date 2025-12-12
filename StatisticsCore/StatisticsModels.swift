import Foundation

public enum StatsPeriod {
    case day
    case week
    case month
}

public struct VisitorsSummary {
    public let total: Int
    public let trendsIsPositive: Bool
    public let trendText: String
}

public struct ProfileVisitor {
    public let id: String
    public let name: String
    public let age: Int
    public let avatarUrl: URL?
    public let isOnline: Bool
    
    public init(id: String, name: String, age: Int, avatarUrl: URL?, isOnline: Bool) {
        self.id = id
        self.name = name
        self.age = age
        self.avatarUrl = avatarUrl
        self.isOnline = isOnline
    }
}

public struct GenderDistribution {
    public let malePercent: Int
    public let femalePercent: Int
}

public struct GenderAgeStats {
    public let male: Int
    public let female: Int
    
    public let ageGroups: [AgeGroupStat]
}

public struct AgeGroupStat {
    public let range: String
    public let percent: Int
}

public struct FollowersSummary {
    public let newFollowers: Int
    public let unfollowed: Int
}

public struct StatisticsSnapshot {
    public let visitorsSummary: VisitorsSummary
    public let frequentVisitors: [ProfileVisitor]
    public let genderAge: GenderAgeStats
    public let genderDistribution: GenderDistribution
    public let ageGroups: [AgeGroupStat]
    public let followersSummary: FollowersSummary
}
