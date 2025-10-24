import { NitroModules } from 'react-native-nitro-modules';
import type { FastImagePicker } from './FastImagePicker.nitro';
import { PermissionsAndroid, Platform } from 'react-native';

const FastImagePickerHybridObject =
  NitroModules.createHybridObject<FastImagePicker>('FastImagePicker');

export async function pickImage() {
  if (Platform.OS === 'android') {
    const grant = await PermissionsAndroid.request(
      PermissionsAndroid.PERMISSIONS.READ_MEDIA_IMAGES
    );
    if (grant === 'granted') {
      return FastImagePickerHybridObject.pickImage();
    }
    throw 'PERMISSION_DENIED';
  }
  return FastImagePickerHybridObject.pickImage();
}

export async function pickMultipleImage() {
  if (Platform.OS === 'android') {
    const grant = await PermissionsAndroid.request(
      PermissionsAndroid.PERMISSIONS.READ_MEDIA_IMAGES
    );
    if (grant === 'granted') {
      return FastImagePickerHybridObject.pickMultipleImage();
    }
    throw 'PERMISSION_DENIED';
  }
  return FastImagePickerHybridObject.pickMultipleImage();
}
