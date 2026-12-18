import Foundation
import Contacts

struct ContactDTO: Codable, Identifiable {
    let id: String
    let givenName: String
    let familyName: String
    let fullName: String
    let phone: String
    let email: String
    let organization: String
}

final class ContactsManager {
    static let shared = ContactsManager()
    private let store = CNContactStore()

    private init() {}

    func requestAccess(completion: @escaping (Bool) -> Void) {
        let status = CNContactStore.authorizationStatus(for: .contacts)
        switch status {
        case .authorized:
            completion(true)
        case .notDetermined:
            store.requestAccess(for: .contacts) { granted, _ in
                completion(granted)
            }
        default:
            completion(false)
        }
    }

    func fetchContacts(query: String? = nil, completion: @escaping (Result<[ContactDTO], Error>) -> Void) {
        requestAccess { granted in
            guard granted else {
                completion(.failure(NSError(
                    domain: "AirTransfer",
                    code: 403,
                    userInfo: [NSLocalizedDescriptionKey: "Contacts permission denied. Enable it in iPhone Settings > AirTransfer > Contacts."]
                )))
                return
            }

            DispatchQueue.global(qos: .userInitiated).async {
                let keys: [CNKeyDescriptor] = [
                    CNContactIdentifierKey as CNKeyDescriptor,
                    CNContactGivenNameKey as CNKeyDescriptor,
                    CNContactFamilyNameKey as CNKeyDescriptor,
                    CNContactPhoneNumbersKey as CNKeyDescriptor,
                    CNContactEmailAddressesKey as CNKeyDescriptor,
                    CNContactOrganizationNameKey as CNKeyDescriptor
                ]
                var results: [ContactDTO] = []
                let request = CNContactFetchRequest(keysToFetch: keys)
                request.sortOrder = .givenName

                do {
                    try self.store.enumerateContacts(with: request) { contact, _ in
                        let full = "\(contact.givenName) \(contact.familyName)".trimmingCharacters(in: .whitespaces)
                        let phone = contact.phoneNumbers.first?.value.stringValue ?? ""
                        let email = (contact.emailAddresses.first?.value as String?) ?? ""
                        let org = contact.organizationName

                        if let q = query?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !q.isEmpty {
                            let haystack = "\(full) \(phone) \(email) \(org)".lowercased()
                            if !haystack.contains(q) { return }
                        }

                        results.append(ContactDTO(
                            id: contact.identifier,
                            givenName: contact.givenName,
                            familyName: contact.familyName,
                            fullName: full.isEmpty ? (org.isEmpty ? phone : org) : full,
                            phone: phone,
                            email: email,
                            organization: org
                        ))
                    }
                    completion(.success(results))
                } catch {
                    completion(.failure(error))
                }
            }
        }
    }

    func addContact(givenName: String, familyName: String, phone: String, email: String, organization: String, completion: @escaping (Result<Void, Error>) -> Void) {
        requestAccess { granted in
            guard granted else {
                completion(.failure(NSError(domain: "AirTransfer", code: 403, userInfo: [NSLocalizedDescriptionKey: "Contacts permission denied"])))
                return
            }
            let contact = CNMutableContact()
            contact.givenName = givenName
            contact.familyName = familyName
            contact.organizationName = organization
            if !phone.isEmpty {
                contact.phoneNumbers = [CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: phone))]
            }
            if !email.isEmpty {
                contact.emailAddresses = [CNLabeledValue(label: CNLabelWork, value: email as NSString)]
            }
            let req = CNSaveRequest()
            req.add(contact, toContainerWithIdentifier: nil)
            do {
                try self.store.execute(req)
                completion(.success(()))
            } catch {
                completion(.failure(error))
            }
        }
    }

    func updateContact(id: String, givenName: String, familyName: String, phone: String, email: String, organization: String, completion: @escaping (Result<Void, Error>) -> Void) {
        requestAccess { granted in
            guard granted else {
                completion(.failure(NSError(domain: "AirTransfer", code: 403, userInfo: [NSLocalizedDescriptionKey: "Contacts permission denied"])))
                return
            }
            let keys: [CNKeyDescriptor] = [
                CNContactGivenNameKey as CNKeyDescriptor,
                CNContactFamilyNameKey as CNKeyDescriptor,
                CNContactPhoneNumbersKey as CNKeyDescriptor,
                CNContactEmailAddressesKey as CNKeyDescriptor,
                CNContactOrganizationNameKey as CNKeyDescriptor
            ]
            do {
                let contact = try self.store.unifiedContact(withIdentifier: id, keysToFetch: keys)
                guard let mutable = contact.mutableCopy() as? CNMutableContact else { return }
                mutable.givenName = givenName
                mutable.familyName = familyName
                mutable.organizationName = organization
                mutable.phoneNumbers = phone.isEmpty ? [] : [CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: phone))]
                mutable.emailAddresses = email.isEmpty ? [] : [CNLabeledValue(label: CNLabelWork, value: email as NSString)]
                let req = CNSaveRequest()
                req.update(mutable)
                try self.store.execute(req)
                completion(.success(()))
            } catch {
                completion(.failure(error))
            }
        }
    }

    func deleteContact(id: String, completion: @escaping (Result<Void, Error>) -> Void) {
        requestAccess { granted in
            guard granted else {
                completion(.failure(NSError(domain: "AirTransfer", code: 403, userInfo: [NSLocalizedDescriptionKey: "Contacts permission denied"])))
                return
            }
            do {
                let contact = try self.store.unifiedContact(withIdentifier: id, keysToFetch: [CNContactIdentifierKey as CNKeyDescriptor])
                guard let mutable = contact.mutableCopy() as? CNMutableContact else { return }
                let req = CNSaveRequest()
                req.delete(mutable)
                try self.store.execute(req)
                completion(.success(()))
            } catch {
                completion(.failure(error))
            }
        }
    }
}
