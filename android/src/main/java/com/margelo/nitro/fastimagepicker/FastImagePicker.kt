package com.margelo.nitro.fastimagepicker
  
import com.facebook.proguard.annotations.DoNotStrip

@DoNotStrip
class FastImagePicker : HybridFastImagePickerSpec() {
  override fun multiply(a: Double, b: Double): Double {
    return a * b
  }
}
