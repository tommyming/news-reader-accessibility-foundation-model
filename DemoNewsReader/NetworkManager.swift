//
//  NetworkManager.swift
//  DemoNewsReader
//
//  Created by tommyhan on 1/6/2026.
//

import Foundation

// MARK: - Network Error Enum
enum NetworkError: Error {
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int)
    case decodingError(Error)
    case unknown(Error)
    
    var localizedDescription: String {
        switch self {
        case .invalidURL: return "The URL provided was invalid."
        case .invalidResponse: return "The server returned an invalid response."
        case .httpError(let statusCode): return "HTTP Error: Status code \(statusCode)."
        case .decodingError(let error): return "Failed to decode data: \(error.localizedDescription)"
        case .unknown(let error): return "An unknown error occurred: \(error.localizedDescription)"
        }
    }
}

// MARK: - Network Manager
final class NetworkManager {
    
    // Shared singleton instance (optional, but common for global access)
    static let shared = NetworkManager()
    
    private let session: URLSession
    
    // Inject URLSession to make it easily testable (mockable)
    init(session: URLSession = .shared) {
        self.session = session
    }
    
    /// Perfroms a network request and decodes the JSON response into a Decodable type.
    /// - Parameters:
    ///   - urlString: The string endpoint.
    ///   - method: HTTP Method (e.g., "GET", "POST"). Defaults to "GET".
    ///   - body: Optional Encodable body for POST/PUT requests.
    /// - Returns: A decoded object of type `T`.
    func request<T: Decodable>(
        _ urlString: String,
        method: String = "GET",
        body: Data? = nil
    ) async throws -> T {
        
        // 1. Validate URL
        guard let url = URL(string: urlString) else {
            throw NetworkError.invalidURL
        }
        
        // 2. Configure Request
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        
        do {
            // 3. Perform Network Call
            let (data, response) = try await session.data(for: request)
            
            // 4. Validate HTTP Response
            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.invalidResponse
            }
            
            guard (200...299).contains(httpResponse.statusCode) else {
                throw NetworkError.httpError(statusCode: httpResponse.statusCode)
            }
            
            // 5. Decode JSON Data
            do {
                let decoder = JSONDecoder()
                // Handles camelCase swift properties if API uses snake_case
                decoder.keyDecodingStrategy = .convertFromSnakeCase
                return try decoder.decode(T.self, from: data)
            } catch {
                throw NetworkError.decodingError(error)
            }
            
        } catch let error as NetworkError {
            throw error
        } catch {
            throw NetworkError.unknown(error)
        }
    }
}
