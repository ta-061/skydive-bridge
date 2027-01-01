func total(seats: Int, discounted: Bool) -> Int {
    let price = 120
    let subtotal = seats * price
    let savings = discounted ? subtotal / 5 : 0
    return subtotal - savings
}
