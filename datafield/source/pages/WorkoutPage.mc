import Toybox.Graphics;
import Toybox.Lang;

// Workout: the interval — target in Watts, push or ease, time in target and the next
// step. Connect IQ gives a data field no API for the structured workout the device is
// running (docs/01-product-spec.md §2.7), so the target and the step length come from
// the settings, like the manual FTP and W'. With no target the page steps aside.
class WorkoutPage extends Page {

    function name() as String {
        return title(Rez.Strings.PageWorkout);
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
        var w = dc.getWidth();
        var m = DeviceProfile.margin(dc);
        var top = DeviceProfile.contentTop(dc, cfg.layout);
        var body = DeviceProfile.contentH(dc, cfg.layout);
        var labelFont = DeviceProfile.labelFont(dc);
        var valueFont = DeviceProfile.valueFont(dc);

        if (cfg.wTarget <= 0.0) {
            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, top + body / 3, DeviceProfile.bigFont(dc), "--",
                        Graphics.TEXT_JUSTIFY_CENTER);
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, top + body * 60 / 100, labelFont,
                        "set a target in the settings", Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }

        // target, big; current power under it
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, top + (body * 16) / 100, DeviceProfile.bigFont(dc),
                    cfg.wTarget.format("%.0f") + " W",
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var powerY = top + (body * 44) / 100;
        dc.setColor(e.wInTarget ? Palette.good(light) : Palette.muted(light),
                    Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, powerY, valueFont, Values.text("power", e, cfg),
                    Graphics.TEXT_JUSTIFY_CENTER);

        // the step: a bar, then push or ease and the time in target
        var barY = powerY + dc.getFontHeight(valueFont) + 8;
        var barW = w - 2 * m;
        var barH = DeviceProfile.isCompact(dc) ? 6 : 8;
        dc.setColor(Palette.line(light), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(m, barY, barW, barH);
        var stepSec = (cfg.wStepSec > 0) ? cfg.wStepSec : 300;
        var stepLeft = e.wStepLeft;
        if (stepLeft < 0) { stepLeft = 0; }
        var done = stepSec - stepLeft;
        dc.setColor(Palette.good(light), Graphics.COLOR_TRANSPARENT);
        var fill = (barW * done) / stepSec;
        if (fill > 0) { dc.fillRectangle(m, barY, fill, barH); }

        var infoY = barY + barH + 8;
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(m, infoY, labelFont,
                    e.wInTarget ? "PUSH" : "EASE", Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(w - m, infoY, labelFont,
                    Format.duration(e.wInTargetSec) + " in target",
                    Graphics.TEXT_JUSTIFY_RIGHT);
        dc.drawText(m, infoY + 18, labelFont,
                    "STEP " + (e.wStepCount + 1).toString(), Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(w - m, infoY + 18, labelFont,
                    Format.duration(stepLeft) + " left", Graphics.TEXT_JUSTIFY_RIGHT);

        if (e.wFlash > 0) {
            dc.setColor(Palette.warn(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, infoY + 38, labelFont, "STEP DONE",
                        Graphics.TEXT_JUSTIFY_CENTER);
        }

        // one beep per step, consumed here so a redraw cannot repeat it
        if (e.wBeep) {
            Tones.stepDone();
            e.wBeep = false;
        }
    }
}
