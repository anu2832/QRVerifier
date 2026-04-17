import Foundation

enum VerificationStatus: String, Codable {
    case genuine
    case unverified

    var displayName: String {
        switch self {
        case .genuine:    return Strings.Status.genuine
        case .unverified: return Strings.Status.unverified
        }
    }
}

struct Product: Equatable, Hashable, Identifiable {
    let id: String
    let name: String
    let brand: String?
    let category: String?
    let imageURL: URL?
    let ingredients: String?
    let quantity: String?
    let nutritionGrade: String?
    let status: VerificationStatus
}

extension Product {
    static let mockGenuine = Product(
        id: "3017624010701",
        name: "Nutella",
        brand: "Ferrero",
        category: "Breakfasts, Spreads, Sweet spreads, Cocoa and hazelnuts spreads",
        imageURL: URL(string: "https://images.openfoodfacts.org/images/products/301/762/401/0701/front_en.400.jpg"),
        ingredients: "Sugar, palm oil, hazelnuts 13%, skimmed milk powder 8.7%, fat-reduced cocoa 7.4%, emulsifier (lecithins), vanillin.",
        quantity: "400 g",
        nutritionGrade: "e",
        status: .genuine
    )

    static let mockUnverified = Product(
        id: "0000000000000",
        name: Strings.Common.unknownProduct,
        brand: nil,
        category: nil,
        imageURL: nil,
        ingredients: nil,
        quantity: nil,
        nutritionGrade: nil,
        status: .unverified
    )
}

struct OpenFoodFactsResponse: Decodable {
    let code: String?
    let status: Int
    let statusVerbose: String?
    let product: OpenFoodFactsProduct?

    enum CodingKeys: String, CodingKey {
        case code, status, product
        case statusVerbose = "status_verbose"
    }
}

struct OpenFoodFactsProduct: Decodable {
    let productName: String?
    let brands: String?
    let categories: String?
    let imageFrontURL: String?
    let imageURL: String?
    let ingredientsText: String?
    let quantity: String?
    let nutritionGrades: String?

    enum CodingKeys: String, CodingKey {
        case productName      = "product_name"
        case brands
        case categories
        case imageFrontURL    = "image_front_url"
        case imageURL         = "image_url"
        case ingredientsText  = "ingredients_text"
        case quantity
        case nutritionGrades  = "nutrition_grades"
    }
}

extension Product {
    static func from(response: OpenFoodFactsResponse, fallbackCode: String) -> Product {
        let off = response.product
        let rawName = off?.productName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasName = rawName?.isEmpty == false

        let status: VerificationStatus =
            (response.status == 1 && hasName) ? .genuine : .unverified

        let imageString = off?.imageFrontURL ?? off?.imageURL
        let imageURL = imageString.flatMap { URL(string: $0) }

        return Product(
            id: response.code ?? fallbackCode,
            name: hasName ? rawName! : Strings.Common.unknownProduct,
            brand: off?.brands?.nonEmpty,
            category: off?.categories?.nonEmpty,
            imageURL: imageURL,
            ingredients: off?.ingredientsText?.nonEmpty,
            quantity: off?.quantity?.nonEmpty,
            nutritionGrade: off?.nutritionGrades?.nonEmpty?.lowercased(),
            status: status
        )
    }
}

private extension String {
    var nonEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
