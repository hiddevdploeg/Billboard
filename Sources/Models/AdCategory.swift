//
//  AdCategory.swift
//  Billboard
//
//  Created by Hidde van der Ploeg on 29/11/2024.
//

public enum AdCategory: String, CaseIterable, Sendable {
  case none
  case books
  case business
  case developerTools
  case education
  case entertainment
  case finance
  case foodAndDrink
  case games
  case graphicsAndDesign
  case health
  case lifestyle
  case magazinesAndNewspapers
  case medical
  case music
  case navigation
  case news
  case photoAndVideo
  case productivity
  case reference
  case shopping
  case socialNetworking
  case sports
  case stickers
  case travel
  case utilities
  case weather

  public var title: String {
    switch self {
    case .developerTools:
      "Developer Tools"
    case .foodAndDrink:
      "Food & Drink"
    case .graphicsAndDesign:
      "Graphics & Design"
    case .health:
      "Health & Fitness"
    case .magazinesAndNewspapers:
      "Magazines & Newspapers"
    case .photoAndVideo:
      "Photo & Video"
    case .socialNetworking:
      "Social Networking"
    default:
      self.rawValue.capitalized
    }
  }
}

extension AdCategory {
  public init(genreID: Int) {
    self = Self.appleGenres[genreID] ?? .none
  }

  static let appleGenres: [Int: Self] = [
    6000: .business, 6001: .weather, 6002: .utilities, 6003: .travel, 6004: .sports,
    6005: .socialNetworking, 6006: .reference, 6007: .productivity, 6008: .photoAndVideo,
    6009: .news, 6010: .navigation, 6011: .music, 6012: .lifestyle, 6013: .health,
    6014: .games, 6015: .finance, 6016: .entertainment, 6017: .education, 6018: .books,
    6020: .medical, 6021: .magazinesAndNewspapers, 6023: .foodAndDrink,
    6025: .stickers, 6024: .shopping, 6026: .developerTools, 6027: .graphicsAndDesign,
  ]
}
