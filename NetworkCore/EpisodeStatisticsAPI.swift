import Foundation
import RxSwift

public struct EpisodeStatisticsResponseDTO: Decodable {
    public let statistics: [EpisodeStatisticsItemDTO]
}

public struct EpisodeStatisticsItemDTO: Decodable {
    public let userId: Int
    public let type: String
    public let dates: [Int]
}

public protocol EpisodeStatisticsAPIProtocol {
    func fetchStatistics() -> Single<[EpisodeStatisticsItemDTO]>
}

public final class EpisodeStatisticsAPI: EpisodeStatisticsAPIProtocol {
    private let baseURL = URL(string: "http://test-case.rikmasters.ru/api/episode")!
    
    public init() {}
    
    public func fetchStatistics() -> Single<[EpisodeStatisticsItemDTO]> {
        Single.create { [baseURL] single in
            Task {
                do {
                    let url = baseURL.appendingPathComponent("statistics/")
                    var request = URLRequest(url: url)
                    request.httpMethod = "GET"
                    
                    let (data, response) = try await URLSession.shared.data(for: request)
                    
                    guard
                        let httpResponse = response as? HTTPURLResponse,
                        200..<300 ~= httpResponse.statusCode
                    else {
                        throw NSError(
                            domain: "EpisodeStatisticsAPI",
                            code: 0,
                            userInfo: [NSLocalizedDescriptionKey: "Invalid server response for /api/episode/statistics/"]
                        )
                    }
                    
                    let decoder = JSONDecoder()
                    decoder.keyDecodingStrategy = .convertFromSnakeCase
                    
                    let responseDTO = try decoder.decode(EpisodeStatisticsResponseDTO.self, from: data)
                    single(.success(responseDTO.statistics))
                } catch {
                    single(.failure(error))
                }
            }
            
            return Disposables.create()
        }
    }
}
