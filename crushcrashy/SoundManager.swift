import AVFoundation

@Observable
class SoundManager {
    private var bgPlayer: AVAudioPlayer?
    private var sfxPlayer: AVAudioPlayer?

    func startBackgroundMusic() {
        let data = generateMelody()
        bgPlayer = try? AVAudioPlayer(data: data)
        bgPlayer?.numberOfLoops = -1
        bgPlayer?.volume = 0.3
        bgPlayer?.play()
    }

    func stopBackgroundMusic() {
        bgPlayer?.stop()
    }

    func playMatch() {
        let data = generateTone(frequency: 880, duration: 0.12, volume: 0.4)
        sfxPlayer = try? AVAudioPlayer(data: data)
        sfxPlayer?.play()
    }

    func playCombo() {
        let data = generateTone(frequency: 1100, duration: 0.18, volume: 0.5)
        sfxPlayer = try? AVAudioPlayer(data: data)
        sfxPlayer?.play()
    }

    func playWin() {
        let data = generateChord(frequencies: [523.25, 659.25, 783.99], duration: 0.6, volume: 0.5)
        sfxPlayer = try? AVAudioPlayer(data: data)
        sfxPlayer?.play()
    }

    func playFail() {
        let data = generateTone(frequency: 220, duration: 0.4, volume: 0.3)
        sfxPlayer = try? AVAudioPlayer(data: data)
        sfxPlayer?.play()
    }

    private func generateTone(frequency: Double, duration: Double, volume: Float) -> Data {
        let sampleRate = 44100.0
        let numSamples = Int(sampleRate * duration)
        var samples = [Float](repeating: 0, count: numSamples)

        for i in 0..<numSamples {
            let t = Double(i) / sampleRate
            let envelope = min(1.0, min(t * 40, (duration - t) * 40))
            samples[i] = Float(sin(2.0 * .pi * frequency * t) * envelope) * volume
        }

        return wavData(samples: samples, sampleRate: Int(sampleRate))
    }

    private func generateChord(frequencies: [Double], duration: Double, volume: Float) -> Data {
        let sampleRate = 44100.0
        let numSamples = Int(sampleRate * duration)
        var samples = [Float](repeating: 0, count: numSamples)

        for i in 0..<numSamples {
            let t = Double(i) / sampleRate
            let envelope = min(1.0, min(t * 20, (duration - t) * 10))
            var sample = 0.0
            for freq in frequencies {
                sample += sin(2.0 * .pi * freq * t)
            }
            samples[i] = Float(sample / Double(frequencies.count) * envelope) * volume
        }

        return wavData(samples: samples, sampleRate: Int(sampleRate))
    }

    private func generateMelody() -> Data {
        let sampleRate = 44100.0
        let bpm = 100.0
        let beatDuration = 60.0 / bpm
        let notes: [(Double, Double)] = [
            (392.00, 1), (440.00, 1), (523.25, 2),
            (440.00, 1), (523.25, 1), (587.33, 2),
            (523.25, 1), (440.00, 1), (392.00, 2),
            (349.23, 1), (392.00, 1), (440.00, 2),
            (523.25, 1), (587.33, 1), (659.25, 2),
            (587.33, 1), (523.25, 1), (440.00, 2),
            (392.00, 1), (349.23, 1), (330.00, 2),
            (349.23, 1), (392.00, 1), (440.00, 2),
        ]

        var totalBeats = 0.0
        for note in notes { totalBeats += note.1 }
        let totalDuration = totalBeats * beatDuration
        let numSamples = Int(sampleRate * totalDuration)
        var samples = [Float](repeating: 0, count: numSamples)

        var currentSample = 0
        for (freq, beats) in notes {
            let dur = beats * beatDuration
            let count = Int(sampleRate * dur)
            for i in 0..<count {
                let t = Double(i) / sampleRate
                let envelope = min(1.0, min(t * 15, (dur - t) * 8))
                let wave = sin(2.0 * .pi * freq * t) * 0.3 + sin(2.0 * .pi * freq * 2.0 * t) * 0.1
                let idx = currentSample + i
                if idx < numSamples {
                    samples[idx] = Float(wave * envelope) * 0.25
                }
            }
            currentSample += count
        }

        return wavData(samples: samples, sampleRate: Int(sampleRate))
    }

    private func wavData(samples: [Float], sampleRate: Int) -> Data {
        let numSamples = samples.count
        let dataSize = numSamples * 2
        let fileSize = 44 + dataSize

        var data = Data()
        data.append(contentsOf: "RIFF".utf8)
        data.append(contentsOf: withUnsafeBytes(of: UInt32(fileSize - 8).littleEndian) { Array($0) })
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        data.append(contentsOf: withUnsafeBytes(of: UInt32(16).littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: UInt16(1).littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: UInt16(1).littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: UInt32(sampleRate).littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: UInt32(sampleRate * 2).littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: UInt16(2).littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: UInt16(16).littleEndian) { Array($0) })
        data.append(contentsOf: "data".utf8)
        data.append(contentsOf: withUnsafeBytes(of: UInt32(dataSize).littleEndian) { Array($0) })

        for sample in samples {
            let clamped = max(-1.0, min(1.0, sample))
            let intSample = Int16(clamped * Float(Int16.max))
            data.append(contentsOf: withUnsafeBytes(of: intSample.littleEndian) { Array($0) })
        }

        return data
    }
}
