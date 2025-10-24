package com.margelo.nitro.fastimagepicker

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.MediaStore
import com.facebook.proguard.annotations.DoNotStrip
import com.margelo.nitro.core.Promise
import com.margelo.nitro.NitroModules

@DoNotStrip
class FastImagePicker() : HybridFastImagePickerSpec() {

  companion object {
    var instance: FastImagePicker? = null
  }

  init {
    instance = this
  }

  private val PICK_SINGLE_IMAGE = 1001
  private val PICK_MULTIPLE_IMAGE = 1002

  private var pendingSingle: Promise<String>? = null
  private var pendingMultiple: Promise<Array<String>>? = null

  // ---------------- Single Image ----------------
  override fun pickImage(): Promise<String> {
    val promise = Promise<String>()
    pendingSingle = promise

    val activity = NitroModules.applicationContext?.currentActivity
    if (activity == null) {
      promise.reject(Error("No current activity"))
      return promise
    }

    val intent = Intent(Intent.ACTION_PICK, MediaStore.Images.Media.EXTERNAL_CONTENT_URI)
    activity.startActivityForResult(intent, PICK_SINGLE_IMAGE)

    return promise
  }

  // ---------------- Multiple Images ----------------
  override fun pickMultipleImage(): Promise<Array<String>> {
    val promise = Promise<Array<String>>()
    pendingMultiple = promise

    val activity = NitroModules.applicationContext?.currentActivity
    if (activity == null) {
      promise.reject(Error("No current activity"))
      return promise
    }

    val intent = Intent(Intent.ACTION_PICK).apply {
      type = "image/*"
      putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
    }

    activity.startActivityForResult(Intent.createChooser(intent, "Select Pictures"), PICK_MULTIPLE_IMAGE)

    return promise
  }

  // ---------------- Activity Result ----------------
  fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    when (requestCode) {
      PICK_SINGLE_IMAGE -> {
        val promise = pendingSingle
        pendingSingle = null

        if (resultCode == Activity.RESULT_OK && data != null) {
          val uri: Uri? = data.data
          if (uri != null) {
            promise?.resolve(uri.toString())
          } else {
            promise?.reject(Error("Image URI is null"))
          }
        } else {
          promise?.reject(Error("Image picking cancelled"))
        }
      }

      PICK_MULTIPLE_IMAGE -> {
        val promise = pendingMultiple
        pendingMultiple = null

        if (resultCode == Activity.RESULT_OK && data != null) {
          val uris = mutableListOf<String>()

          val clipData = data.clipData
          if (clipData != null) {
            for (i in 0 until clipData.itemCount) {
              uris.add(clipData.getItemAt(i).uri.toString())
            }
          } else {
            data.data?.let { uris.add(it.toString()) }
          }

          if (uris.isNotEmpty()) {
            promise?.resolve(uris.toTypedArray())
          } else {
            promise?.reject(Error("No images selected"))
          }
        } else {
          promise?.reject(Error("Image picking cancelled"))
        }
      }
    }
  }
}
