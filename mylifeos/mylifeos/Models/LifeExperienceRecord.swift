import Foundation

struct LifeExperienceAttachment: Codable, Equatable, Identifiable {
    enum Source: String, Codable {
        case asset
        case localFile
    }

    var id: String
    var source: Source
    var value: String

    static func asset(_ name: String, id: String = UUID().uuidString) -> Self {
        Self(id: id, source: .asset, value: name)
    }
}

struct LifeExperienceImportantStory: Codable, Equatable, Identifiable {
    var id: String
    var event: String
    var location: String
    var meaning: String
}

struct LifeExperienceContent: Codable, Equatable, Identifiable {
    var id: String
    var event: String
    var environment: String
    var feelings: String
}

struct LifeExperienceRecord: Codable, Equatable, Identifiable {
    var id: String
    var year: String
    var date: String
    var title: String
    var location: String
    var summary: String
    var heroAssetName: String
    var quote: String
    var thoughts: String
    var story: String
    var experiences: [LifeExperienceContent]
    var age: String
    var season: String
    var yearTagline: String
    var yearNarrative: String
    var importantMoments: [String]
    var keywords: [String]
    var lifeStage: String
    var importantStories: [LifeExperienceImportantStory]
    var retrospective: String
    var retrospectiveDate: String
    var isFavorite: Bool
    var supplements: [String]
    var attachments: [LifeExperienceAttachment]
    var relatedExperienceIDs: [String]
    var documentCount: Int

    var yearSub: String {
        guard date.count >= 10 else { return "" }
        return String(date.suffix(5)).replacingOccurrences(of: ".", with: ".")
    }

    var photoCount: Int { attachments.count }

    mutating func prepareForPersistence() {
        let hasText: (String) -> Bool = {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        experiences.removeAll {
            !hasText($0.event) && !hasText($0.environment) && !hasText($0.feelings)
        }
        importantStories.removeAll {
            !hasText($0.event) && !hasText($0.location) && !hasText($0.meaning)
        }
        quote = experiences.first?.event ?? ""
        story = experiences.first?.environment ?? ""
        thoughts = experiences.first?.feelings ?? ""
    }
}

extension LifeExperienceRecord {
    static let seeds: [LifeExperienceRecord] = [
        LifeExperienceRecord(
            id: "2001", year: "2001", date: "2001.08.12", title: "来到这个世界", location: "江西小城",
            summary: "出生在江西一座小城，家人把我带进烟火气很足的日常。", heroAssetName: "1f4",
            quote: "来到这个世界，被家人温柔地接住。",
            thoughts: "虽然没有记忆，但从照片和家人的描述中感受到温暖。",
            story: "江西小城，家庭给予了最初的生活体验。",
            experiences: [
                LifeExperienceContent(
                    id: "2001-experience-1",
                    event: "来到这个世界，被家人温柔地接住。",
                    environment: "江西小城，家庭给予了最初的生活体验。",
                    feelings: "虽然没有记忆，但从照片和家人的描述中感受到温暖。"
                ),
            ],
            age: "0岁", season: "夏天", yearTagline: "那一年，我被家人温柔地接住",
            yearNarrative: "这一年，我来到江西的一座小城。虽然还没有清晰的记忆，但家人的讲述和旧照片，让我知道自己从爱与烟火气中出发。",
            importantMoments: ["出生", "家庭环境变化", "开始认识这个世界"],
            keywords: ["归属", "家庭", "开始"],
            lifeStage: "童年 · 起点",
            importantStories: [
                LifeExperienceImportantStory(id: "2001-story-1", event: "第一次拍照片", location: "家里", meaning: "留下人生最初的记忆证明"),
                LifeExperienceImportantStory(id: "2001-story-2", event: "第一次听家人讲小时候故事", location: "", meaning: "形成对家庭的连接"),
            ],
            retrospective: "25 岁的我回想这段经历：\n虽然没有亲历般清晰的记忆，但家人的讲述让我知道，自己一直被温柔地接住。",
            retrospectiveDate: "2026.07.15",
            isFavorite: false, supplements: [],
            attachments: [.asset("6eb", id: "2001-a"), .asset("105fa", id: "2001-b"), .asset("e8e", id: "2001-c")],
            relatedExperienceIDs: ["2005", "2008", "2015"], documentCount: 6
        ),
        LifeExperienceRecord(
            id: "2005", year: "2005", date: "2005.06.01", title: "第一次有记忆", location: "江西 小城",
            summary: "开始有了清晰的记忆，喜欢和小伙伴一起玩耍。", heroAssetName: "e8e",
            quote: "那时候的我，第一次感觉世界很大，每天都充满了新奇的发现。",
            thoughts: "我很喜欢和小伙伴一起玩，我们会在小路上骑车，在河边捞小鱼，感觉每天都很快乐。\n那时候对未来没有想太多，只希望每天都有好玩的事。",
            story: "在这一年，你开始拥有清晰的记忆，享受和朋友玩耍的时光，对世界充满好奇和探索的欲望。",
            experiences: [
                LifeExperienceContent(
                    id: "2005-experience-1",
                    event: "那时候的我，第一次感觉世界很大，每天都充满了新奇的发现。",
                    environment: "在这一年，你开始拥有清晰的记忆，享受和朋友玩耍的时光，对世界充满好奇和探索的欲望。",
                    feelings: "我很喜欢和小伙伴一起玩，我们会在小路上骑车，在河边捞小鱼，感觉每天都很快乐。\n那时候对未来没有想太多，只希望每天都有好玩的事。"
                ),
            ],
            age: "4岁", season: "春天", yearTagline: "那一年，我开始真正感受这个世界",
            yearNarrative: "这是我第一次拥有清晰的记忆。开始记得和小伙伴一起玩耍，放学后在田野里追蝴蝶，捉迷藏，笑声很大很大。",
            importantMoments: ["第一次上幼儿园", "学会骑三轮车", "第一次看到彩虹，觉得很神奇"],
            keywords: ["好奇", "快乐", "伙伴", "探索", "简单"],
            lifeStage: "童年 · 探索",
            importantStories: [
                LifeExperienceImportantStory(id: "2005-story-1", event: "第一次上幼儿园", location: "江西小城", meaning: "开始进入集体生活"),
                LifeExperienceImportantStory(id: "2005-story-2", event: "学会骑三轮车", location: "家附近", meaning: "感受到自己探索世界的能力"),
            ],
            retrospective: "25 岁的我回想这段经历：\n现在回头看，那段无忧无虑的时光真的很珍贵。那是我第一次感受到纯粹的快乐，也让我一直很珍惜简单的关系和美好的瞬间。",
            retrospectiveDate: "2025.05.20",
            isFavorite: false, supplements: [],
            attachments: [.asset("e8e", id: "2005-a"), .asset("d874", id: "2005-b"), .asset("6eb", id: "2005-c")],
            relatedExperienceIDs: ["2001", "2015", "2023"], documentCount: 4
        ),
        LifeExperienceRecord(
            id: "2008", year: "2008", date: "2008.09.01", title: "小学阶段", location: "江西 小城",
            summary: "进入学校，结识了很多朋友，学习新的知识。", heroAssetName: "3642",
            quote: "课本和朋友一起，把熟悉的小城慢慢变成了更大的世界。",
            thoughts: "我开始喜欢学习新知识，也开始在集体里找到自己的位置。朋友、课堂和放学后的游戏组成了那段日常。",
            story: "进入小学后，你第一次持续地在课堂、规则与同伴关系里成长，也逐渐建立起对学习和友谊的理解。",
            experiences: [
                LifeExperienceContent(
                    id: "2008-experience-1",
                    event: "课本和朋友一起，把熟悉的小城慢慢变成了更大的世界。",
                    environment: "进入小学后，你第一次持续地在课堂、规则与同伴关系里成长，也逐渐建立起对学习和友谊的理解。",
                    feelings: "我开始喜欢学习新知识，也开始在集体里找到自己的位置。朋友、课堂和放学后的游戏组成了那段日常。"
                ),
            ],
            age: "7岁", season: "秋天", yearTagline: "那一年，课本和朋友打开了更大的世界",
            yearNarrative: "进入小学后，课堂、朋友和放学后的游戏组成了新的日常。我开始喜欢学习，也在集体里找到自己的位置。",
            importantMoments: ["第一次戴上红领巾", "认识新的同桌", "独立完成第一份作业"],
            keywords: ["学习", "朋友", "课堂", "成长", "认真"],
            lifeStage: "童年 · 学习",
            importantStories: [
                LifeExperienceImportantStory(id: "2008-story-1", event: "第一次戴上红领巾", location: "学校", meaning: "感受到集体中的归属感"),
                LifeExperienceImportantStory(id: "2008-story-2", event: "认识新的同桌", location: "教室", meaning: "开始建立新的友谊"),
            ],
            retrospective: "25 岁的我回想这段经历：\n小学让我第一次明白，成长不只是学会知识，也是在朋友和规则中慢慢认识自己。",
            retrospectiveDate: "2026.07.15",
            isFavorite: false, supplements: [],
            attachments: [.asset("3642", id: "2008-a"), .asset("d874", id: "2008-b"), .asset("e8e", id: "2008-c")],
            relatedExperienceIDs: ["2005", "2015", "2023"], documentCount: 8
        ),
        LifeExperienceRecord(
            id: "2015", year: "2015", date: "2015.09.01", title: "青春的开始", location: "江西 小城",
            summary: "性格开始变化，有了自己的想法，喜欢写日记和音乐。", heroAssetName: "d874",
            quote: "我开始把没有说出口的话写下来，也第一次认真观察自己的内心。",
            thoughts: "青春让我变得敏感，也让我拥有更多自己的判断。日记和音乐成了安放情绪、整理想法的地方。",
            story: "这一阶段，你的关注从外部世界转向内心。记录、音乐与独处帮助你形成更清晰的自我意识。",
            experiences: [
                LifeExperienceContent(
                    id: "2015-experience-1",
                    event: "我开始把没有说出口的话写下来，也第一次认真观察自己的内心。",
                    environment: "这一阶段，你的关注从外部世界转向内心。记录、音乐与独处帮助你形成更清晰的自我意识。",
                    feelings: "青春让我变得敏感，也让我拥有更多自己的判断。日记和音乐成了安放情绪、整理想法的地方。"
                ),
            ],
            age: "14岁", season: "秋天", yearTagline: "那一年，我开始认真观察自己的内心",
            yearNarrative: "青春让我变得敏感，也让我拥有更多自己的判断。日记和音乐成了安放情绪、整理想法的地方。",
            importantMoments: ["写下第一篇日记", "找到最喜欢的歌曲", "第一次为选择坚持到底"],
            keywords: ["青春", "日记", "音乐", "独立", "变化"],
            lifeStage: "青春 · 成长",
            importantStories: [
                LifeExperienceImportantStory(id: "2015-story-1", event: "写下第一篇日记", location: "家里", meaning: "开始主动记录和理解自己"),
                LifeExperienceImportantStory(id: "2015-story-2", event: "找到最喜欢的歌曲", location: "", meaning: "音乐成为安放情绪的方式"),
            ],
            retrospective: "25 岁的我回想这段经历：\n那些写进日记却没有说出口的话，帮助我形成了今天理解自己、整理情绪的方式。",
            retrospectiveDate: "2026.07.15",
            isFavorite: false, supplements: [],
            attachments: [.asset("d874", id: "2015-a"), .asset("3642", id: "2015-b"), .asset("517f", id: "2015-c")],
            relatedExperienceIDs: ["2005", "2008", "2023"], documentCount: 7
        ),
        LifeExperienceRecord(
            id: "2023", year: "2023", date: "2023.09.01", title: "考上大学", location: "新的城市",
            summary: "离开家乡，来到新的城市，开启了全新生活。", heroAssetName: "517f",
            quote: "离开熟悉的地方，我第一次真正把生活握在自己手里。",
            thoughts: "兴奋里夹着紧张。我期待新的朋友和知识，也担心自己能不能适应陌生城市的节奏。",
            story: "进入大学不只是一次升学，也是你第一次长时间离开熟悉环境、独立安排生活并为自己负责。",
            experiences: [
                LifeExperienceContent(
                    id: "2023-experience-1",
                    event: "离开熟悉的地方，我第一次真正把生活握在自己手里。",
                    environment: "进入大学不只是一次升学，也是你第一次长时间离开熟悉环境、独立安排生活并为自己负责。",
                    feelings: "兴奋里夹着紧张。我期待新的朋友和知识，也担心自己能不能适应陌生城市的节奏。"
                ),
            ],
            age: "22岁", season: "秋天", yearTagline: "那一年，我第一次把生活握在自己手里",
            yearNarrative: "离开家乡来到新的城市，兴奋里夹着紧张。我开始独立安排生活，也第一次真正为自己的选择负责。",
            importantMoments: ["收到大学录取通知", "第一次独自离开家乡", "认识新的朋友"],
            keywords: ["大学", "远方", "独立", "期待", "启程"],
            lifeStage: "青年 · 启程",
            importantStories: [
                LifeExperienceImportantStory(id: "2023-story-1", event: "收到大学录取通知", location: "家里", meaning: "确认了人生的新方向"),
                LifeExperienceImportantStory(id: "2023-story-2", event: "第一次独自离开家乡", location: "新的城市", meaning: "开始独立安排生活"),
            ],
            retrospective: "25 岁的我回想这段经历：\n离开熟悉环境带来的不安，后来变成了独立生活和主动选择的起点。",
            retrospectiveDate: "2026.07.15",
            isFavorite: false, supplements: [],
            attachments: [.asset("517f", id: "2023-a"), .asset("d874", id: "2023-b"), .asset("3642", id: "2023-c")],
            relatedExperienceIDs: ["2008", "2015", "2005"], documentCount: 5
        ),
    ]
}

extension LifeExperienceRecord {
    private enum CodingKeys: String, CodingKey {
        case id, year, date, title, location, summary, heroAssetName
        case quote, thoughts, story, experiences, age, season, yearTagline, yearNarrative
        case importantMoments, keywords, lifeStage, importantStories, retrospective, retrospectiveDate
        case isFavorite, supplements, attachments
        case relatedExperienceIDs, documentCount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedID = try container.decode(String.self, forKey: .id)
        id = decodedID
        let fallback = Self.seeds.first { $0.id == decodedID }

        year = try container.decode(String.self, forKey: .year)
        date = try container.decode(String.self, forKey: .date)
        title = try container.decode(String.self, forKey: .title)
        location = try container.decode(String.self, forKey: .location)
        summary = try container.decode(String.self, forKey: .summary)
        heroAssetName = try container.decode(String.self, forKey: .heroAssetName)
        quote = try container.decode(String.self, forKey: .quote)
        thoughts = try container.decode(String.self, forKey: .thoughts)
        story = try container.decode(String.self, forKey: .story)
        experiences = try container.decodeIfPresent([LifeExperienceContent].self, forKey: .experiences)
            ?? [LifeExperienceContent(
                id: "\(decodedID)-experience-1",
                event: quote,
                environment: story,
                feelings: thoughts
            )]
        age = try container.decodeIfPresent(String.self, forKey: .age) ?? fallback?.age ?? ""
        season = try container.decodeIfPresent(String.self, forKey: .season) ?? fallback?.season ?? ""
        yearTagline = try container.decodeIfPresent(String.self, forKey: .yearTagline) ?? fallback?.yearTagline ?? ""
        yearNarrative = try container.decodeIfPresent(String.self, forKey: .yearNarrative) ?? fallback?.yearNarrative ?? ""
        importantMoments = try container.decodeIfPresent([String].self, forKey: .importantMoments) ?? fallback?.importantMoments ?? []
        keywords = try container.decodeIfPresent([String].self, forKey: .keywords) ?? fallback?.keywords ?? []
        lifeStage = try container.decodeIfPresent(String.self, forKey: .lifeStage) ?? fallback?.lifeStage ?? ""
        importantStories = try container.decodeIfPresent([LifeExperienceImportantStory].self, forKey: .importantStories)
            ?? fallback?.importantStories
            ?? importantMoments.enumerated().map { offset, event in
                LifeExperienceImportantStory(
                    id: "\(decodedID)-legacy-story-\(offset)",
                    event: event,
                    location: "",
                    meaning: ""
                )
            }
        retrospective = try container.decodeIfPresent(String.self, forKey: .retrospective) ?? fallback?.retrospective ?? ""
        retrospectiveDate = try container.decodeIfPresent(String.self, forKey: .retrospectiveDate) ?? fallback?.retrospectiveDate ?? ""
        isFavorite = try container.decode(Bool.self, forKey: .isFavorite)
        supplements = try container.decode([String].self, forKey: .supplements)
        attachments = try container.decode([LifeExperienceAttachment].self, forKey: .attachments)
        relatedExperienceIDs = try container.decode([String].self, forKey: .relatedExperienceIDs)
        documentCount = try container.decode(Int.self, forKey: .documentCount)
    }
}
