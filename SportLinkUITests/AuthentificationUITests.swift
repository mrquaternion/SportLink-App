//
//  AuthenticationUITests.swift
//  SportLinkUITests
//
//  Created by Mathias La Rochelle on 2025-07-31.
//

import XCTest

final class AuthenticationUITests: XCTestCase {
    
    var app: XCUIApplication!
    
    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING", "RESET_AUTH_STATE"]
        app.launchEnvironment = ["UI_TESTING": "1"]
    }
    
    override func tearDownWithError() throws {
        app = nil
    }
    
    @MainActor
    func testSignInWithValidInfo() throws {
        app.launch()
        signOutBeforeSigningIn()
        fillAndSubmitForm(email: "testing@example.com", password: "test123")
        
        // MARK: Page Home
        let tabBarAppears = app.buttons["Home"].waitForExistence(timeout: 10)
        let loadingAppears = app.activityIndicators.firstMatch.waitForExistence(timeout: 3)
        
        XCTAssertTrue(tabBarAppears || loadingAppears, "Should show the app Home page, or at least an authenticated view.")
    }
    
    @MainActor
    func testSignInWithInvalidInfo() throws {
        app.launch()
        signOutBeforeSigningIn()
        fillAndSubmitForm(email: "invalid@gmail.com", password: "wrongpassword")
        
        // MARK: Error message(s)
        let errorMessage = app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Incorrect'")).firstMatch
        XCTAssertTrue(errorMessage.waitForExistence(timeout: 5), "The error message should appear.")
    }
    
    func signOutBeforeSigningIn() {
        let profileButton = app.buttons["Profil"]
        if profileButton.waitForExistence(timeout: 10) {
            profileButton.tap()
            
            let signOutButton = app.buttons["Sign Out"]
            XCTAssertTrue(signOutButton.exists, "The Sign Out button does not exist.")
            signOutButton.tap()
        }
    }
    
    @discardableResult
    func fillAndSubmitForm(email: String, password: String) -> Bool {
        let welcomeText = app.staticTexts["Welcome to SportLink!"]
        XCTAssertTrue(welcomeText.waitForExistence(timeout: 5))

        let emailField = app.textFields.matching(identifier: "champDeTexte").firstMatch
        XCTAssertTrue(emailField.exists, "The email text field does not exist.")
        emailField.tap()
        emailField.typeText(email)

        let passwordField = app.secureTextFields.matching(identifier: "champAvecOeilActive").firstMatch
        XCTAssertTrue(passwordField.exists, "The password text field does not exist.")
        passwordField.tap()
        passwordField.typeText(password)

        app.keyboards.buttons["Return"].tap()

        let signInButton = app.buttons["Sign In"]
        XCTAssertTrue(signInButton.exists, "The Sign In button does not exist.")
        signInButton.tap()

        return true
    }
    
    @MainActor
    func testRegistrationFlow() throws {
        app.launch()
        signOutBeforeSigningIn()
        
        let welcomeText = app.staticTexts["Welcome to SportLink!"]
        XCTAssertTrue(welcomeText.waitForExistence(timeout: 5))
        
        let registerButton = app.buttons["Register"]
        XCTAssertTrue(registerButton.exists, "The Register button does not exist.")
        registerButton.tap()
        
        let createAccountText = app.staticTexts["Create Your Account"]
        XCTAssertTrue(createAccountText.waitForExistence(timeout: 3))
        
        let textFields = app.textFields.matching(identifier: "champDeTexte")
        if textFields.count == 2 {
            textFields.element(boundBy: 0).tap()
            textFields.element(boundBy: 0).typeText("Test User")

            let timestamp = Int(Date().timeIntervalSince1970)
            let uniqueEmail = "test+\(timestamp)@example.com"
            textFields.element(boundBy: 1).tap()
            textFields.element(boundBy: 1).typeText(uniqueEmail)
        }
        
        let passwordVisibilityButtons = app.buttons.matching(identifier: "basculerVisibiliteMDP")
        for i in 0..<passwordVisibilityButtons.count {
            let button = passwordVisibilityButtons.element(boundBy: i)
            XCTAssertTrue(button.exists, "The toggle visibility button \(i) does not exist.")
            button.tap()
        }
        
        app.keyboards.buttons["Return"].tap()
        
        let passwordTextFields = app.textFields.matching(identifier: "champAvecOeilDesactive")
        if passwordTextFields.count == 2 {
            passwordTextFields.element(boundBy: 0).tap()
            passwordTextFields.element(boundBy: 0).typeText("password123")
            
            passwordTextFields.element(boundBy: 1).tap()
            passwordTextFields.element(boundBy: 1).typeText("password123")
        }
        
        app.keyboards.buttons["Return"].tap()
        
        let continueButton = app.buttons["Continue"]
        XCTAssertTrue(continueButton.exists, "The Continue button does not exist.")
        continueButton.tap()
            
        // MARK: Selection of favorite sports
        let sportSelectionPage = app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Sports'")).firstMatch.waitForExistence(timeout: 5)
        XCTAssertTrue(sportSelectionPage, "Should proceed to sport selection.")
    }
}
