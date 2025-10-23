#include <jni.h>
#include "fastimagepickerOnLoad.hpp"

JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM* vm, void*) {
  return margelo::nitro::fastimagepicker::initialize(vm);
}
