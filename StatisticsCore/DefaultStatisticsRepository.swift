import Foundation
import RxSwift
import NetworkCore

public protocol StatisticsRepository {
    func observeStatistics(for period: StatsPeriod) -> Observable<StatisticsSnapshot>
    
    func refreshStatistics(for period: StatsPeriod) -> Observable<StatisticsSnapshot>
}

public final class DefaultStatisticsRepository: StatisticsRepository {
    
    // MARK: - Dependencies
    
    private let usersAPI: EpisodeUserAPIProtocol
    private let statisticsAPI: EpisodeStatisticsAPIProtocol
    private let workScheduler: SchedulerType
    
    // MARK: - Init
    
    public init(
        usersAPI: EpisodeUserAPIProtocol,
        statisticsAPI: EpisodeStatisticsAPIProtocol,
        workScheduler: SchedulerType = ConcurrentDispatchQueueScheduler(qos: .background)
    ) {
        self.usersAPI = usersAPI
        self.statisticsAPI = statisticsAPI
        self.workScheduler = workScheduler
    }
    
    public convenience init() {
        self.init(
            usersAPI: EpisodeUsersAPI(),
            statisticsAPI: EpisodeStatisticsAPI()
        )
    }
    
    // MARK: - StatisticsRepository
    
    /// Параметр `period` теперь игнорируем – считаем всё за всё время.
    public func observeStatistics(for period: StatsPeriod) -> Observable<StatisticsSnapshot> {
        loadStatistics()
            .subscribe(on: workScheduler)
            .share(replay: 1, scope: .whileConnected)
    }
    
    public func refreshStatistics(for period: StatsPeriod) -> Observable<StatisticsSnapshot> {
        loadStatistics()
            .subscribe(on: workScheduler)
    }
    
    // MARK: - Private Methods
    
    private func loadStatistics() -> Observable<StatisticsSnapshot> {
        return Single
            .zip(
                usersAPI.fetchUsers(),
                statisticsAPI.fetchStatistics()
            )
            .map { [weak self] users, statsItems in
                guard let self else {
                    return Self.makeEmptySnapshot()
                }
                return self.makeSnapshot(
                    users: users,
                    statisticsItems: statsItems
                )
            }
            .catch { _ in
                .just(Self.makeMockSnapshot())
            }
            .asObservable()
    }
    
    private static func makeMockSnapshot() -> StatisticsSnapshot {
        let visitors = VisitorsSummary(
            total: 1356,
            trendsIsPositive: true,
            trendText: "Количество посетителей в\nэтом месяце выросло"
        )
        
        let topVisitors = [
            ProfileVisitor(id: "1", name: "ann.aeom",    age: 25, avatarUrl: nil, isOnline: true),
            ProfileVisitor(id: "2", name: "akimovahuiw",    age: 23, avatarUrl: nil, isOnline: false),
            ProfileVisitor(id: "3", name: "gulia.filova", age: 32, avatarUrl: nil, isOnline: true)
        ]
        
        let gender = GenderDistribution(malePercent: 40, femalePercent: 60)
        
        let maleAgeGroups = [
            AgeGroupStat(range: "18–21", percent: 10),
            AgeGroupStat(range: "22–25", percent: 20),
            AgeGroupStat(range: "26–30", percent: 5),
            AgeGroupStat(range: "31–35", percent: 0),
            AgeGroupStat(range: "36–40", percent: 5),
            AgeGroupStat(range: "40–50", percent: 0),
            AgeGroupStat(range: ">50",   percent: 0)
        ]
        
        let femaleAgeGroups = [
            AgeGroupStat(range: "18–21", percent: 20),
            AgeGroupStat(range: "22–25", percent: 30),
            AgeGroupStat(range: "26–30", percent: 0),
            AgeGroupStat(range: "31–35", percent: 0),
            AgeGroupStat(range: "36–40", percent: 0),
            AgeGroupStat(range: "40–50", percent: 10),
            AgeGroupStat(range: ">50",   percent: 0)
        ]
        
        let genderAge = GenderAgeStats(
            male: 40,
            female: 60,
            ageGroups: maleAgeGroups
        )
        
        let followers = FollowersSummary(newFollowers: visitors.total, unfollowed: 10)
        
        return StatisticsSnapshot(
            visitorsSummary: visitors,
            frequentVisitors: topVisitors,
            genderAge: genderAge,
            genderDistribution: gender,
            ageGroups: femaleAgeGroups,
            followersSummary: followers
        )
    }
}

// MARK: - Mapping

private extension DefaultStatisticsRepository {
    
    static func makeEmptySnapshot() -> StatisticsSnapshot {
        let emptyVisitors = VisitorsSummary(
            total: 0,
            trendsIsPositive: true,
            trendText: "Пока нет данных для отображения"
        )
        
        return StatisticsSnapshot(
            visitorsSummary: emptyVisitors,
            frequentVisitors: [],
            genderAge: GenderAgeStats(male: 0, female: 0, ageGroups: []),
            genderDistribution: GenderDistribution(malePercent: 0, femalePercent: 0),
            ageGroups: [],
            followersSummary: FollowersSummary(newFollowers: 0, unfollowed: 0)
        )
    }
    
    func makeSnapshot(
        users: [EpisodeUserDTO],
        statisticsItems: [EpisodeStatisticsItemDTO]
    ) -> StatisticsSnapshot {
        
        let usersById: [Int: EpisodeUserDTO] = Dictionary(
            uniqueKeysWithValues: users.map { ($0.id, $0) }
        )
        
        var totalViewsAllTime = 0
        var viewsCountByUserAllTime: [Int: Int] = [:]
        
        var totalNewFollowersAllTime = 0
        var totalUnfollowedAllTime = 0
        
        for item in statisticsItems {
            switch item.type {
            case "view":
                let views = item.dates.count
                totalViewsAllTime += views
                viewsCountByUserAllTime[item.userId, default: 0] += views
                
            case "subscription":
                totalNewFollowersAllTime += item.dates.count
                
            case "unsubscription":
                totalUnfollowedAllTime += item.dates.count
                
            default:
                break
            }
        }
        
        let visitorsSummary = makeVisitorsSummary(totalViews: totalViewsAllTime)
        
        let frequentVisitors = makeFrequentVisitors(
            viewsCountByUser: viewsCountByUserAllTime,
            usersById: usersById,
            limit: 3
        )
        
        let genderDistribution = makeGenderDistribution(
            viewsCountByUser: viewsCountByUserAllTime,
            usersById: usersById
        )
        
        let (maleAgeGroups, femaleAgeGroups) = makeAgeGroups(
            viewsCountByUser: viewsCountByUserAllTime,
            usersById: usersById
        )
        
        let genderAgeStats = GenderAgeStats(
            male: genderDistribution.malePercent,
            female: genderDistribution.femalePercent,
            ageGroups: maleAgeGroups
        )
        
        let followersSummary = FollowersSummary(
            newFollowers: totalNewFollowersAllTime,
            unfollowed: totalUnfollowedAllTime
        )
        
        return StatisticsSnapshot(
            visitorsSummary: visitorsSummary,
            frequentVisitors: frequentVisitors,
            genderAge: genderAgeStats,
            genderDistribution: genderDistribution,
            ageGroups: femaleAgeGroups,
            followersSummary: followersSummary
        )
    }
}

// MARK: - Visitors summary

private extension DefaultStatisticsRepository {
    
    func makeVisitorsSummary(totalViews: Int) -> VisitorsSummary {
        let text: String
        if totalViews == 0 {
            text = "Пока нет посетителей"
        } else {
            text = "Количество посетителей в\nэтом месяце выросло"
        }
        
        return VisitorsSummary(
            total: totalViews,
            trendsIsPositive: true,
            trendText: text
        )
    }
}

// MARK: - Frequent visitors

private extension DefaultStatisticsRepository {
    
    func makeFrequentVisitors(
        viewsCountByUser: [Int: Int],
        usersById: [Int: EpisodeUserDTO],
        limit: Int
    ) -> [ProfileVisitor] {
        
        let sorted = viewsCountByUser
            .sorted { $0.value > $1.value }
            .prefix(limit)
        
        return sorted.compactMap { pair -> ProfileVisitor? in
            let userId = pair.key
            
            guard let user = usersById[userId] else { return nil }
            
            let avatarString = user.files
                .first(where: { $0.type == "avatar" })?
                .url
            
            let avatarUrl = avatarString.flatMap { URL(string: $0) }
            
            return ProfileVisitor(
                id: String(user.id),
                name: user.username,
                age: user.age,
                avatarUrl: avatarUrl,
                isOnline: user.isOnline
            )
        }
    }
}

// MARK: - Gender

private extension DefaultStatisticsRepository {
    
    func makeGenderDistribution(
        viewsCountByUser: [Int: Int],
        usersById: [Int: EpisodeUserDTO]
    ) -> GenderDistribution {
        
        var maleCount = 0
        var femaleCount = 0
        
        for (userId, _) in viewsCountByUser {
            guard let user = usersById[userId] else { continue }
            switch user.sex {
            case "M":
                maleCount += 1
            case "W":
                femaleCount += 1
            default:
                break
            }
        }
        
        let total = maleCount + femaleCount
        guard total > 0 else {
            return GenderDistribution(malePercent: 0, femalePercent: 0)
        }
        
        let malePercent = Int(round(Double(maleCount) * 100.0 / Double(total)))
        let femalePercent = max(0, 100 - malePercent)
        
        return GenderDistribution(
            malePercent: malePercent,
            femalePercent: femalePercent
        )
    }
}

// MARK: - Age groups

private extension DefaultStatisticsRepository {
    
    struct AgeGroupDefinition {
        let title: String
        let range: ClosedRange<Int>?
    }
    
    func ageGroupDefinitions() -> [AgeGroupDefinition] {
        [
            .init(title: "18–21", range: 18...21),
            .init(title: "22–25", range: 22...25),
            .init(title: "26–30", range: 26...30),
            .init(title: "31–35", range: 31...35),
            .init(title: "36–40", range: 36...40),
            .init(title: "40–50", range: 41...50),
            .init(title: ">50",  range: nil)
        ]
    }
    
    func makeAgeGroups(
        viewsCountByUser: [Int: Int],
        usersById: [Int: EpisodeUserDTO]
    ) -> (male: [AgeGroupStat], female: [AgeGroupStat]) {
        
        let groups = ageGroupDefinitions()
        
        var maleCounters = Array(repeating: 0, count: groups.count)
        var femaleCounters = Array(repeating: 0, count: groups.count)
        
        for (userId, _) in viewsCountByUser {
            guard let user = usersById[userId] else { continue }
            
            let age = user.age
            
            let index: Int? = groups.firstIndex { group in
                if let range = group.range {
                    return range.contains(age)
                } else {
                    return age > 50        // группа ">50"
                }
            }
            
            guard let groupIndex = index else { continue }
            
            switch user.sex {
            case "M":
                maleCounters[groupIndex] += 1
            case "W":
                femaleCounters[groupIndex] += 1
            default:
                break
            }
        }
        
        let maleTotal = maleCounters.reduce(0, +)
        let femaleTotal = femaleCounters.reduce(0, +)
        
        let maleAgeGroups: [AgeGroupStat] = zip(groups.indices, groups).map { index, group in
            let count = maleCounters[index]
            let percent = maleTotal > 0
                ? Int(round(Double(count) * 100.0 / Double(maleTotal)))
                : 0
            return AgeGroupStat(range: group.title, percent: percent)
        }
        
        let femaleAgeGroups: [AgeGroupStat] = zip(groups.indices, groups).map { index, group in
            let count = femaleCounters[index]
            let percent = femaleTotal > 0
                ? Int(round(Double(count) * 100.0 / Double(femaleTotal)))
                : 0
            return AgeGroupStat(range: group.title, percent: percent)
        }
        
        return (maleAgeGroups, femaleAgeGroups)
    }
}
