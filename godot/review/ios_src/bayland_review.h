// The store's rating sheet for Godot on iOS (bayland_toolkit/godot/review). The iOS twin of
// android_src/.../BaylandReview.kt: the same singleton name, method and signal, so
// BaylandStoreReview doesn't know which platform it runs on.

#pragma once

#include "core/object/class_db.h"
#include "core/object/object.h"

class BaylandReview : public Object {
	GDCLASS(BaylandReview, Object);

protected:
	static void _bind_methods();

public:
	void requestReview();
};

void register_bayland_review_types();
void unregister_bayland_review_types();
