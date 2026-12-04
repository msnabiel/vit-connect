import Foundation

struct AttendancePlan: Codable, Identifiable {
    struct Week: Codable, Identifiable {
        var id = UUID()
        var attend = 0
        var miss = 0
    }

    var id = UUID()
    var name: String
    var capturedAt = Date.now
    var attended: Int
    var total: Int
    var target: Int
    var weeks = [Week()]

    func projection(through weekCount: Int) -> (percentage: Double?, recovery: Int?) {
        let included = weeks.prefix(max(0, weekCount))
        let futureAttended = attended + included.reduce(0) { $0 + $1.attend }
        let futureTotal = total + included.reduce(0) { $0 + $1.attend + $1.miss }
        guard futureTotal > 0 else { return (nil, nil) }
        let deficit = target * futureTotal - 100 * futureAttended
        let recovery: Int?
        if deficit <= 0 {
            recovery = 0
        } else if target == 100 {
            recovery = nil
        } else {
            let gain = 100 - target
            recovery = (deficit + gain - 1) / gain
        }
        return (100 * Double(futureAttended) / Double(futureTotal), recovery)
    }
}
