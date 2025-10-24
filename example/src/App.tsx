import { Button, StyleSheet, View } from 'react-native';
import { pickImage, pickMultipleImage } from 'react-native-fast-image-picker';

export default function App() {
  return (
    <View style={styles.container}>
      <Button
        title="Pick Single Image"
        onPress={async () => {
          try {
            const result = await pickImage();
            console.log('Single Image:', result);
          } catch (error) {
            console.log('Error picking image:', error);
          }
        }}
      />
      <Button
        title="Pick Multiple Images"
        onPress={async () => {
          try {
            const result = await pickMultipleImage();
            console.log('Multiple Images:', result);
          } catch (error) {
            console.log('Error picking images:', error);
          }
        }}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
});
