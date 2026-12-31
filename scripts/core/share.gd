class_name Share
## Gibt den Einladungslink weiter: im Browser und auf Android über das
## Teilen-Menü des Geräts (WhatsApp und andere), am PC in die Zwischenablage.

## Opens the phone's share sheet (WhatsApp etc.). Browsers only allow
## navigator.share inside a user-activation event (touchend/click/keyup), but
## Godot handles our tap one frame later on touchstart, which doesn't count.
## So the share runs right away if activation is still active, otherwise on
## the finger lifting (the same tap). No share API: copy the link instead.
const SHARE_JS := """(function(u){
  var data = {title: %s, text: %s, url: u};
  function copy(){ try { navigator.clipboard && navigator.clipboard.writeText(u); } catch(e){} }
  if (!navigator.share) { copy(); return; }
  var done = false;
  function go(){
    if (done) return; done = true;
    ['touchend','click','keyup','pointerup'].forEach(function(t){ document.removeEventListener(t, go, true); });
    try { navigator.share(data).catch(function(e){ if (e && e.name !== 'AbortError') copy(); }); } catch(e){ copy(); }
  }
  if (navigator.userActivation && navigator.userActivation.isActive) { go(); return; }
  ['touchend','click','keyup','pointerup'].forEach(function(t){ document.addEventListener(t, go, true); });
})(%s)"""


## Hat dieses Gerät ein Teilen-Menü?
static func has_sheet() -> bool:
	return OS.has_feature("web") or OS.has_feature("android")


static func label() -> String:
	return "Link teilen" if has_sheet() else "Link kopieren"


static func done_note() -> String:
	return "Link kopiert / geteilt" if has_sheet() else "Link kopiert ✓"


static func send(link: String) -> void:
	var text := Lang.t("Spiel mit mir Aurem!")
	if OS.has_feature("web"):
		JavaScriptBridge.eval(SHARE_JS % [JSON.stringify("Aurem 3D"), JSON.stringify(text), JSON.stringify(link)], true)
		return
	# Auch in der App: So bleibt der Link da, wenn man das Teilen-Menü schließt.
	DisplayServer.clipboard_set(link)
	if OS.has_feature("android") and not _android("%s %s" % [text, link]):
		OS.shell_open("https://wa.me/?text=" + ("%s %s" % [text, link]).uri_encode())


## Das Teilen-Menü von Android. false = ging nicht auf.
static func _android(text: String) -> bool:
	if not Engine.has_singleton("AndroidRuntime"):
		return false
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var intent_class = JavaClassWrapper.wrap("android.content.Intent")
	if activity == null or intent_class == null:
		return false
	var intent = intent_class.Intent()
	intent.setAction(intent_class.ACTION_SEND)
	intent.setType("text/plain")
	intent.putExtra(intent_class.EXTRA_TEXT, text)
	activity.startActivity(intent)
	return JavaClassWrapper.get_exception() == null
