## iOS SDK3.0
Neo smartpen SDK(also referred to as ‘Pen SDK’) for iOS. This open-source library allows you to integrate the Neo smartpen - Neo smartpen N2, M1, M1+ and dimo - into your iOS app. 

## Release Notes

### 1.1.5
add exception to setting pen-pressure-sensitivity for FSC sensor type

### 1.1.4
update Dot encoding decoding to complete missing part in 1.1.2 update


### 1.1.3
Fix data type conversion crash issue:



public var twist: UInt16


UInt16 -> [UInt8]

### 1.1.2

**1. Rename `requestDeleteOfflineData()` function in PenController**

   From:
   ```swift
   public func requestDeleteOfflineData(_ section: UInt8, _ owner: UInt32, _ note: [UInt32])
   ```
 
   To:
   ```swift
   public func requestDeleteOfflineDataNote(_ section: UInt8, _ owner: UInt32, _ note: [UInt32])
```


**2. Add a new function for offline page deletion in PenController**
```swift
public func requestDeleteOfflineDataPage(_ section: UInt8,_ owner: UInt32, _ note:UInt32, _ pageList: [UInt32])
```

**For demo of this newly-created function, please look at PenOfflineNoteViewController.swift file in the sample app.**


### How to update the firmware to a specific version
1. Put the update firmware file in the sample project.
2. Add a test button on PenFWUpdateViewController’s view to run this code.

```swift
let url = Bundle.main.url(forResource: “NewFirmwareFile, withExtension: “FileExtension”)
let data = try! Data(contentsOf: url!)
PenHelper.shared.pen?.UpdateFirmware(data, self.deviceName, self.fwServerVer)
```

3. Run the sample app. Connect the pen. Go to ‘Pen Firmware Update’ on the side menu.
4. Tap on the test button to run the code and wait for around one minute to complete. You should see ‘Firmware update finished. Please reconnect the pen.’ popup when the update is completed.

## About Neo smartpen

The Neo smartpen is designed to seamlessly integrate the real and digital worlds by transforming what you write on paper - everything from sketches and designs to business meeting notes - to your iOS, Android and Windows devices. It works in tandem with N notebooks, powered by NeoLAB Convergence’s patented Ncode™ technology and the accompanying application, Neo Notes. Find out more at www.neosmartpen.com
Tutorial video - https://goo.gl/MQaVwY


## About Ncode™: service development guide

‘Natural Handwriting’ technology based on Ncode™(Microscopic data patterns containing various types of data) is a handwriting stroke recovery technology that digitizes paper coordinates obtained by optical pen devices such as Neo smartpen. The coordinates then can be used to store handwriting stroke information, analyzed to extract meaning based on user preferences and serve as the basis for many other types of services. 

Click the link below to view a beginners guide to Ncode technology. 
[https://github.com/NeoSmartpen/Documentations/blob/master/Ncode™ Service Development Getting Started Guide v1.01.pdf](https://github.com/NeoSmartpen/Documentations/blob/master/Ncode%E2%84%A2%20Service%20Development%20Getting%20Started%20Guide%20v1.01.pdf)


## Requirements

- OS X is required for all iOS development
- You need Xcode. If you don’t have it, you can download it from the App Store.
- Swift version 4.0 or above.
- iOS version 10.0 or above.


## Supported models

- Neo smartpen N2(F120, F121)
- Neo smartpen M1(F50)
- Neo smartpen M1+(F51)
- Neo smartpen Dimo(F30)
- Neo smartpen LAMY_safari(F80)
- Neo smartpen A1(F151)
- Neo smartpen R1(F40)

## Getting started

NISDK3 Document link : [https://github.com/NeoSmartpen/iOS-SDK3.0/blob/master/NISDK3.pdf ](https://github.com/NeoSmartpen/iOS-SDK3.0/blob/master/NISDK3.pdf)


## Example project

The app in [`Example/`](Example) shows how to use the SDK to connect a pen, draw live handwriting and manage the pen. It also includes a guided calibration tool that lets it draw Ncode notebooks it has no layout file for.

### Running it

1. Clone this repository into a folder named `iOS-SDK3.0`. The project looks for the SDK as a local Swift package under that name.
2. Open `Example/NISDK3.xcodeproj` in Xcode. CocoaPods is not needed.
3. Choose your development team, then run the `NISDK3-Example` scheme on an iPhone or iPad with iOS 17.6 or later. The iOS Simulator has no Bluetooth, so it can't connect to a pen.
4. Tap the crossed-out pencil, allow Bluetooth, and choose your pen. If the list is empty, tap refresh.

### Features

| Area | What it does |
|---|---|
| **Connection** | Finds nearby pens, lists each one once, connects and disconnects, and asks for the pen's password if it has one |
| **Live writing** | Draws ink as you write and shows the current page and note number. Pinch to zoom. If hover is turned on, it also shows where the pen tip is |
| **Page layout** | Draws pages at their true proportions. Includes layouts, page images and covers for notes 234 and 261 (section 3, owner 27) |
| **Other notebooks** | Offers calibration for any notebook without a layout. If you skip it, the page starts at 130 × 210 mm and grows to fit your writing |
| **Printed symbols** | Shows an alert when you write on a printed symbol in one of the two included notebooks |
| **Offline data** | Lists notes and pages stored on the pen, downloads a note's strokes, and deletes notes or pages |
| **Pen information** | Shows the pen's name, battery level, memory use and password attempts |
| **Pen settings** | Changes the auto power-off time, auto power-on, beep, pen cap, hover, password, and eco mode on pens that support it |
| **Firmware** | Checks for, downloads and installs pen firmware |
| **Localization** | Text set in code is in a string catalog (`Localizable.xcstrings`), currently in English |

The firmware screen contacts NeoLAB's server over HTTP. It is the only part of the example that uses the network.

Ink is kept in memory only. It is cleared when you change pages or close the app.

### Notebook calibration

Calibration works out a notebook's page size and printed ruling from a few pen marks. It needs no layout file, account or internet connection.

It opens by itself after your first stroke in a notebook without a layout. You can also start it with the ruler button once you have written on a page. Each step is shown and spoken, and the app moves on after each pen mark, so you can keep your eyes on the paper. Calibration leaves about a dozen small marks, so use a spare page.

| 1. Corners | 2. Paper type | 3. Spacing | 4. Check |
|:---:|:---:|:---:|:---:|
| <img src="docs/images/calibration-1-corners.png" width="190" alt="Calibration screen asking for a tap on the top left corner"> | <img src="docs/images/calibration-2-paper-type.png" width="190" alt="Page divided into quarters for plain, lined, grid and dotted"> | <img src="docs/images/calibration-3-spacing.png" width="190" alt="Calibration screen asking for a tap on a line a few rows down"> | <img src="docs/images/calibration-4-check.png" width="190" alt="Calibration screen asking to trace a printed row"> |
| Tap the four corners. The size is matched to a common paper size when it is close to one. | Tap the quarter of your page that matches: plain, lined, grid or dotted. | Tap the top line, the next one, one a few lines down, one near the middle and the bottom one. Grid and dotted paper need one more tap, at the end of the top row. | Trace a printed line. If it matches, the layout is saved. On plain paper, tap the first corner again instead. |

The page is then drawn with its own ruling, with your ink in the right place:

| Lined | Dotted |
|:---:|:---:|
| <img src="docs/images/calibration-result-lined.png" width="190" alt="Ink on a calibrated lined page"> | <img src="docs/images/calibration-result-dotted.png" width="190" alt="Ink on a calibrated dotted page"> |

*Screenshots were taken in the iOS Simulator with simulated pen input.*

- **Mistakes:** if a mark doesn't make sense, the app says why and asks again. If the spacing is still uncertain, it asks for another tap.
- **Optional controls:** correct the page size, start over, mute the voice, or choose Not Now.
- **Storage:** layouts are saved on the device in `NotebookLayouts.json`, by section, owner and note.
- **Limitations:** left and right pages share one layout, and printed artwork is not reproduced.

| File | Role |
|---|---|
| `CalibrationSession.swift` | Works out the layout from pen strokes. Has no UI or SDK dependencies |
| `NotebookLayout.swift` | The layout model, its ruling, and storage |
| `CalibrationView.swift` | The guided screen and spoken instructions |
| `RulingView.swift` | Draws the ruling behind the ink |

**Possible future SDK feature:** calibration is currently part of the example app only, not the `NISDK3` library. It could be made available in the SDK in the future, so that any app can support Ncode notebooks without needing a layout file for each one.


## LICENSE

Copyright©2017 by NeoLAB Convergence, Inc. All page content is property of NeoLAB Convergence Inc. <https://neolab.net> 

### 1. GPL license v3 - for non-commercial purpose 
For non-commercial use, follow the terms of the GNU General Public License. 

GPL License v3 is a free software: you can run, copy, redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation. 

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details. 

You should have received a copy of the GNU General Public License along with the program. If not, see <https://www.gnu.org/licenses/>. 


### 2. Commercial license - for commercial purpose 

For commercial use, it is not necessary or required to open up your source code. Technical support from NeoLAB Convergence, inc is available upon your request. 

Please contact our support team via email for the terms and conditions of this license. 

- Global: global@neolab.net
- Korea: biz1@neolab.net

Feel free to leave any comment or feedback [here](https://github.com/NeoSmartpen/IOS-SDK2.0/issues)


## Open Source Library

- And we are using the following open sources.

### SWXMLHash ([https://github.com/drmohundro/SWXMLHash](https://github.com/drmohundro/SWXMLHash))

The MIT License (MIT)

Copyright (c) 2014 David Mohundro
 
Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
"Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to
the following conditions:
 
The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.
 
THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE
LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION
OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION
WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

### zlib ([https://github.com/madler/zlib](https://github.com/madler/zlib))
  version 1.2.11, January 15th, 2017

  Copyright (C) 1995-2017 Jean-loup Gailly and Mark Adler

  This software is provided 'as-is', without any express or implied
  warranty.  In no event will the authors be held liable for any damages
  arising from the use of this software.

  Permission is granted to anyone to use this software for any purpose,
  including commercial applications, and to alter it and redistribute it
  freely, subject to the following restrictions:

  1. The origin of this software must not be misrepresented; you must not
     claim that you wrote the original software. If you use this software
     in a product, an acknowledgment in the product documentation would be
     appreciated but is not required.
  2. Altered source versions must be plainly marked as such, and must not be
     misrepresented as being the original software.
  3. This notice may not be removed or altered from any source distribution.

  Jean-loup Gailly        Mark Adler
  jloup@gzip.org          madler@alumni.caltech.edu
