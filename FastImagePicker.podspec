require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))

Pod::Spec.new do |s|
  s.name         = "FastImagePicker"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = package["homepage"]
  s.license      = package["license"]
  s.authors      = package["author"]

  s.platforms    = { :ios => min_ios_version_supported }
  s.source       = { :git => "https://github.com/lvthong312/react-native-fast-image-picker.git", :tag => "#{s.version}" }


  # s.source_files = [
  #   "ios/**/*.{swift}",
  #   "ios/**/*.{m,mm}",
  #   "cpp/**/*.{hpp,cpp}",
  # ]
s.source_files = [
    "ios/**/*.{swift}",
    "ios/**/*.{m,mm}",
    "cpp/**/*.{hpp,cpp}",
    # THÊM CÁC FILE NITRO C++ GENERATED
    "nitrogen/generated/shared/cpp/*.hpp",
    "nitrogen/generated/shared/cpp/*.cpp",
]

# ĐỊNH NGHĨA CÁC HEADER CÔNG KHAI
s.public_header_files = [
    "ios/**/*.h", # Các header Objective-C/C++ thông thường
    "nitrogen/generated/shared/cpp/*.hpp", # Tường minh thêm các header Nitro
]

s.preserve_paths = [
    "nitrogen/generated/shared/cpp/*.hpp",
    "nitrogen/generated/shared/cpp/*.cpp",
    # ... và các file generated khác nếu cần
]
  s.dependency 'React-jsi'
  s.dependency 'React-callinvoker'
  load 'nitrogen/generated/ios/FastImagePicker+autolinking.rb'
  add_nitrogen_files(s)

  install_modules_dependencies(s)
end
