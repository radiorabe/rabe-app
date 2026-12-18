#include "my_application.h"

int main(int argc, char** argv) {
  // libmpv (media_kit) registers its audio stream as "mpv" and
  // just_audio_media_kit exposes no way to set mpv's audio-client-name, so
  // name the stream via the PulseAudio / PipeWire client environment instead.
  g_setenv("PULSE_PROP_OVERRIDE_application.name", "RaBe Radio", TRUE);
  g_setenv("PULSE_PROP_OVERRIDE_application.id", APPLICATION_ID, TRUE);
  g_setenv("PULSE_PROP_OVERRIDE_application.icon_name", APPLICATION_ID, TRUE);
  g_setenv("PIPEWIRE_PROPS",
           "{ application.name = \"RaBe Radio\" application.id = " APPLICATION_ID
           " application.icon-name = " APPLICATION_ID " }",
           TRUE);
  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
