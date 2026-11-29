import Foundation

public extension AppConfiguration {
    var recordingOptions: RecordingOptions {
        RecordingOptions(
            language: defaultLanguage,
            savesVoiceProfiles: savesVoiceProfilesByDefault,
            microphoneEnabled: microphoneEnabledByDefault,
            systemEnabled: systemAudioEnabledByDefault,
            microphoneDeviceID: defaultMicrophoneDeviceID,
            labelsMicrophoneAsMe: labelsMicrophoneAsMeByDefault
        )
    }
}
