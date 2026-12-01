using Toybox.Application;
using Toybox.WatchUi;

// Entry point of the data field application.
// A data field has no network access: everything comes from Activity.Info,
// paired sensors and the Connect IQ settings synced from the phone.
class AiEvolutionApp extends Application.AppBase {

    hidden var _view as AiEvolutionView;

    function initialize() {
        AppBase.initialize();
    }

    // Two-element array: the view plus the delegate that receives taps on touch Edges.
    function getInitialView() as Array {
        _view = new AiEvolutionView();
        return [_view, new AiEvolutionDelegate(_view)];
    }

    // Fired when off-device settings change (Connect app / Garmin Express).
    function onSettingsChanged() as Void {
        if (_view != null) {
            _view.reloadConfig();
        }
    }
}
