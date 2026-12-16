import SwiftUI

public struct DashboardStatsGrid: View {
    public var learnedWords: Int
    public var totalWords: Int
    public var accuracy: Double
    public var studyStreak: Int
    
    public init(
        learnedWords: Int,
        totalWords: Int,
        accuracy: Double,
        studyStreak: Int
    ) {
        self.learnedWords = learnedWords
        self.totalWords = totalWords
        self.accuracy = accuracy
        self.studyStreak = studyStreak
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("學習數據")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
                .padding(.horizontal, 24)
            
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                // Stat 1: Learned Words
                statBox(
                    title: "已學習單字",
                    value: "\(learnedWords)",
                    subTitle: "目標路徑進度",
                    iconName: "book.closed.fill",
                    color: .purple
                )
                
                // Stat 2: Total Words (3,600)
                statBox(
                    title: "核心單字庫",
                    value: "\(totalWords)",
                    subTitle: "TOEIC 核心單字",
                    iconName: "books.vertical.fill",
                    color: .blue
                )
                
                // Stat 3: Accuracy
                statBox(
                    title: "測驗正確率",
                    value: String(format: "%.1f%%", accuracy),
                    subTitle: "答題掌握度",
                    iconName: "percent",
                    color: .green
                )
                
                // Stat 4: Study Streak
                statBox(
                    title: "連續學習",
                    value: "\(studyStreak) 天",
                    subTitle: "Study Streak",
                    iconName: "flame.fill",
                    color: .orange
                )
            }
            .padding(.horizontal, 24)
        }
    }
    
    @ViewBuilder
    private func statBox(
        title: String,
        value: String,
        subTitle: String,
        iconName: String,
        color: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.12))
                        .frame(width: 32, height: 32)
                    Image(systemName: iconName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(color)
                }
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 3) {
                Text(value)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)
                
                Text(subTitle)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 3)
    }
}
