//
//  FirestoreStorageInfrastructureRepository.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-03-03.
//

import FirebaseStorage
import FirebaseFirestore
import UIKit

protocol InfrastructureRepository {
    /**
        Fetches all photos associated with a given infrastructure ID in parallel.
     
        - Parameter infraID: The unique identifier of the infrastructure.
     
        - Returns: An array of `UIImage`. Returns an empty array if no images exist.
     */
    func fetchInfrastructurePhotos(for infraID: String) async throws -> [(String, UIImage)]
    
    /**
        Retrieves the downloadable image URLs for a given infrastructure ID.
     
        - Parameter infraID: The unique identifier of the infrastructure.
        
        - Returns: An array of `URL` pointing to the images.
        
        - Throws: An error if the URLs cannot be retrieved.
     */
    func getImageURLs(for infraID: String) async throws -> [(String, URL)]
    
    /**
        Downloads a photo from a given URL.
     
        - Parameter url: The remote image URL.
        
        - Returns: A `UIImage` created from the downloaded data.
        
        - Throws: An error if the download fails or the data cannot be converted to an image.
     */
    func downloadPhoto(url: URL) async throws -> UIImage
}

class FirestoreStorageInfrastructureRepository: InfrastructureRepository {
    
    static let shared = FirestoreStorageInfrastructureRepository()
    
    func fetchInfrastructurePhotos(for infraID: String) async throws -> [(String, UIImage)] {
        let idsAndUrls = try await getImageURLs(for: infraID)
        
        return try await withThrowingTaskGroup(of: (String, UIImage).self) { group in
            for (id, url) in idsAndUrls {
                group.addTask {
                    let image = try await self.downloadPhoto(url: url)
                    return (id, image)
                }
            }
            
            var results: [(String, UIImage)] = []
            for try await result in group {
                results.append(result)
            }
            
            return results
        }
    }
    
    func getImageURLs(for infraID: String) async throws -> [(String, URL)] {
        let folderRef = Storage.storage()
            .reference()
            .child("infrastructures/\(infraID)")
        
        let result = try await folderRef.listAll()
        
        var results: [(String, URL)] = []
        for item in result.items {
            let url = try await item.downloadURL()
            results.append((item.name, url))
        }
        
        return results
    }
    
    func downloadPhoto(url: URL) async throws -> UIImage {
        let (data, _) = try await URLSession.shared.data(from: url)
        
        guard let image = UIImage(data: data) else {
            throw URLError(.cannotDecodeContentData)
        }
        
        return image
    }
}
