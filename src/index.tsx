import { NitroModules } from 'react-native-nitro-modules';
import type { FastImagePicker } from './FastImagePicker.nitro';

const FastImagePickerHybridObject =
  NitroModules.createHybridObject<FastImagePicker>('FastImagePicker');

export function multiply(a: number, b: number): number {
  return FastImagePickerHybridObject.multiply(a, b);
}
