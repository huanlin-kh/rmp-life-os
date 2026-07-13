//
//  PlayerLevelUpSFX.swift
//  mylifeos
//
//  玩家经验等级提升音效。
//

import AVFoundation
import AudioToolbox

@MainActor
enum PlayerLevelUpSFX {
    private static var player: AVAudioPlayer?

    static func play() {
        guard let audioURL = Bundle.main.url(forResource: "shenxiao1", withExtension: "mp3") else {
            AudioServicesPlaySystemSound(1025)
            return
        }

        do {
            let nextPlayer = try AVAudioPlayer(contentsOf: audioURL)
            nextPlayer.volume = 1
            nextPlayer.prepareToPlay()
            player = nextPlayer
            nextPlayer.play()
        } catch {
            AudioServicesPlaySystemSound(1025)
        }
    }
}
