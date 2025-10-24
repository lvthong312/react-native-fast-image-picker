import type { HybridObject } from 'react-native-nitro-modules';

export interface FastImagePicker
  extends HybridObject<{ ios: 'swift'; android: 'kotlin' }> {
  pickImage(): Promise<string>;
  pickMultipleImage(): Promise<string[]>;
}
