using Toybox.Application;
using Toybox.WatchUi;

// Entry point of the data field application.
// A data field has no network access: everything must come from Activity.Info,
// paired sensors and the Connect IQ settings synced from the phone.
class AiEvolutionApp extends Application.AppBase {

    hidden var _view as AiEvolutionView;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as Array {
        _view = new AiEvolutionView();
        return [_view];
    }

    // Called when the user changes a setting on the phone and the device syncs.
    function onSettingsChanged() as Void {
        if (_view != null) {
            _view.reloadConfig();
        }
    }
}
