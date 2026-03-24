#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint controlkit.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'controlkit'
  s.version          = '0.1.0'
  s.summary          = 'ControlKit Flutter desktop and accessibility plugin.'
  s.description      = <<-DESC
ControlKit is a Flutter plugin for gestures, keyboard input, workspace control,
media control, and Android accessibility automation across desktop platforms.
                       DESC
  s.homepage         = 'https://github.com/januscaler/commander'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Januscaler' => 'shivansh@januscaler.com' }

  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'

  s.dependency 'FlutterMacOS'

  s.platform = :osx, '10.11'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
