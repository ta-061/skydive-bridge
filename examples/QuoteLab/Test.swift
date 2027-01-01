import Foundation
@main struct Test {
    static func main() {
        let actual = total(seats: 3, discounted: true)
        guard actual == 288 else {
            print("FAIL  3 seats at 20% off")
            print("Expected $288, got $\(actual)")
            exit(1)
        }
        precondition(total(seats: 1, discounted: false) == 120)
        precondition(total(seats: 3, discounted: false) == 360)
        precondition(total(seats: 1, discounted: true) == 96)
        print("PASS  4 pricing checks")
    }
}
