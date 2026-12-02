import Toybox.Attention;

// Tones: one beep when a workout step ends. The module is not on every device and the
// API docs are explicit: check `Attention has :playTone` before playing, or a device
// with no tone generator throws. Every Edge in the manifest has the speaker.
class Tones {

    static function stepDone() as Void {
        if (Attention has :playTone) {
            Attention.playTone(Attention.TONE_LOUD_BEEP);
        }
    }
}
