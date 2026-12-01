using Toybox.WatchUi;

// Data fields do not receive taps through the View on Edge: the supported path is a
// BehaviorDelegate returned next to the view by AppBase.getInitialView().
class AiEvolutionDelegate extends WatchUi.BehaviorDelegate {

    hidden var _view as AiEvolutionView;

    function initialize(view as AiEvolutionView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        return _view.handleTap(evt.getX(), evt.getY());
    }
}
