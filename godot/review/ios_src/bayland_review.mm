// See bayland_review.h. requestReview() asks StoreKit for the rating sheet in the game's window
// scene. Apple decides whether it appears (at most three times in 365 days; always in debug
// builds, never in TestFlight) and never says whether the player rated, so
// review_finished(true) only means the request was made; false means there was no window
// scene. Either way the game carries on: never wait on it.
//
// Godot runs its main loop on the UIKit main thread on iOS, so the call arrives there. The
// signal is emitted deferred, so a handler never runs inside requestReview().

#include "bayland_review.h"

#include "core/config/engine.h"

#import "drivers/apple_embedded/app_delegate_service.h"
#import "drivers/apple_embedded/godot_view_controller.h"

#import <StoreKit/StoreKit.h>
#import <UIKit/UIKit.h>

void BaylandReview::_bind_methods() {
	ClassDB::bind_method(D_METHOD("requestReview"), &BaylandReview::requestReview);
	ADD_SIGNAL(MethodInfo("review_finished", PropertyInfo(Variant::BOOL, "ran")));
}

void BaylandReview::requestReview() {
	UIViewController *controller = (UIViewController *)GDTAppDelegateService.viewController;
	UIWindowScene *scene = controller.view.window.windowScene;
	if (scene == nil) {
		call_deferred(SNAME("emit_signal"), SNAME("review_finished"), false);
		return;
	}
	// AppStore.requestReview(in:) is Swift-only; this is its Objective-C form (iOS 14+).
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
	[SKStoreReviewController requestReviewInScene:scene];
#pragma clang diagnostic pop
	call_deferred(SNAME("emit_signal"), SNAME("review_finished"), true);
}

// MARK: - Registration (named in BaylandReview.gdip)

static BaylandReview *plugin = nullptr;

void register_bayland_review_types() {
	plugin = memnew(BaylandReview);
	Engine::get_singleton()->add_singleton(Engine::Singleton("BaylandReview", plugin));
}

void unregister_bayland_review_types() {
	if (plugin) {
		memdelete(plugin);
		plugin = nullptr;
	}
}
