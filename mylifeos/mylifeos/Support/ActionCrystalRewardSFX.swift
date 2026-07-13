//
//  ActionCrystalRewardSFX.swift
//  mylifeos
//
//  行动晶石领取音效：每次晶石入账时播放 shengxiao.mp3。
//

import AVFoundation
import AudioToolbox

@MainActor
enum ActionCrystalRewardSFX {
    private static var player: AVAudioPlayer?
    private static var confettiPlayer: AVAudioPlayer?
    private static var victoryRewardPlayer: AVAudioPlayer?
    private static var victoryLootPlayer: AVAudioPlayer?
    private static var rankPromotionPlayer: AVAudioPlayer?

    static func play() {
        guard let audioURL = Bundle.main.url(forResource: "shengxiao", withExtension: "mp3") else {
            AudioServicesPlaySystemSound(1057)
            return
        }

        do {
            let nextPlayer = try AVAudioPlayer(contentsOf: audioURL)
            nextPlayer.volume = 0.95
            nextPlayer.prepareToPlay()
            player = nextPlayer
            nextPlayer.play()
        } catch {
            AudioServicesPlaySystemSound(1057)
        }
    }

    static func playConfettiCelebration() {
        guard let audioURL = Bundle.main.url(forResource: "12", withExtension: "mp3") else {
            AudioServicesPlaySystemSound(1025)
            return
        }

        do {
            let nextPlayer = try AVAudioPlayer(contentsOf: audioURL)
            nextPlayer.volume = 1
            nextPlayer.prepareToPlay()
            confettiPlayer = nextPlayer
            nextPlayer.play()
        } catch {
            AudioServicesPlaySystemSound(1025)
        }
    }

    static func playVictoryLootReward() {
        guard let audioURL = Bundle.main.url(forResource: "jiangli", withExtension: "mp3") else {
            AudioServicesPlaySystemSound(1025)
            return
        }

        do {
            let nextPlayer = try AVAudioPlayer(contentsOf: audioURL)
            nextPlayer.volume = 1
            nextPlayer.prepareToPlay()
            victoryLootPlayer = nextPlayer
            nextPlayer.play()
        } catch {
            AudioServicesPlaySystemSound(1025)
        }
    }

    static func playVictoryRewardCelebration() {
        guard let audioURL = Bundle.main.url(forResource: "jiangli", withExtension: "mp3") else {
            AudioServicesPlaySystemSound(1025)
            return
        }

        do {
            let nextPlayer = try AVAudioPlayer(contentsOf: audioURL)
            nextPlayer.volume = 1
            nextPlayer.prepareToPlay()
            victoryRewardPlayer = nextPlayer
            nextPlayer.play()
        } catch {
            AudioServicesPlaySystemSound(1025)
        }
    }

    static func playRankPromotionCelebration() {
        guard let audioURL = Bundle.main.url(forResource: "shenji", withExtension: "mp3") else {
            AudioServicesPlaySystemSound(1025)
            return
        }

        do {
            let nextPlayer = try AVAudioPlayer(contentsOf: audioURL)
            nextPlayer.volume = 1
            nextPlayer.prepareToPlay()
            rankPromotionPlayer = nextPlayer
            nextPlayer.play()
        } catch {
            AudioServicesPlaySystemSound(1025)
        }
    }
}
