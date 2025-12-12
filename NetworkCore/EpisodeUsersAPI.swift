import Foundation
import RxSwift

public struct EpisodeUsersResponseDTO: Decodable {
    public let users: [EpisodeUserDTO]
}

public struct EpisodeUserDTO: Decodable {
    public let id: Int
    public let sex: String      
    public let username: String
    public let isOnline: Bool
    public let age: Int
    public let files: [EpisodeUserFileDTO]
}

public struct EpisodeUserFileDTO: Decodable {
    public let id: Int
    public let url: String
    public let type: String
}

public protocol EpisodeUserAPIProtocol {
    func fetchUsers() -> Single<[EpisodeUserDTO]>
}

public final class EpisodeUsersAPI: EpisodeUserAPIProtocol {
    private let baseURL = URL(string: "http://test-case.rikmasters.ru/api/episode")!
    
    public init() {}
    
    public func fetchUsers() -> Single<[EpisodeUserDTO]> {
        Single.create { [baseURL] single in
            Task {
                do {
                    let url = baseURL.appendingPathComponent("users/")
                    var request = URLRequest(url: url)
                    request.httpMethod = "GET"
                    
                    let (data, response) = try await URLSession.shared.data(for: request)
                    
                    guard
                        let httpResponse = response as? HTTPURLResponse,
                        200..<300 ~= httpResponse.statusCode
                    else {
                        throw NSError(
                            domain: "EpisodeUsersAPI",
                            code: 0,
                            userInfo: [NSLocalizedDescriptionKey: "Invalid server response for /api/episode/users/"]
                        )
                    }
                    
                    let decoder = JSONDecoder()
                    decoder.keyDecodingStrategy = .convertFromSnakeCase
                    
                    let responseDTO = try decoder.decode(EpisodeUsersResponseDTO.self, from: data)
                    single(.success(responseDTO.users))
                } catch {
                    single(.failure(error))
                }
            }
            
            return Disposables.create()
        }
    }
}
