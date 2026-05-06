import Testing
@testable import PitaCam

struct PitattoTests {
    @Test func moduleLoads() {
        #expect(AppSettings.default.showPitaScore)
    }
}
