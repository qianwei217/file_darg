import 'dart:io' as io; // 使用 'io' 作为前缀以避免与 'Platform' 混淆
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p; // path package for path manipulation
import 'package:path_provider/path_provider.dart';
import 'package:window_manager/window_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 必须加上这一行。
  await windowManager.ensureInitialized();

  if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
    WindowOptions windowOptions = const WindowOptions(
      size: Size(300, 200), // 设置一个初始大小，可以根据内容调整
      alignment: Alignment.topRight,
      skipTaskbar: false, // 在任务栏中显示
      titleBarStyle: TitleBarStyle.hidden, // 隐藏标题栏。注意：在macOS上，标准窗口控制按钮（红绿灯）可能依然可见，除非进行更深度的原生定制。
      alwaysOnTop: true, // 窗口置顶
    );
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
      // await windowManager.setAsFrameless(); // 使用 frameless 会移除整个框架，包括macOS的红绿灯。如果希望保留它们但隐藏标题，注释掉此行。
                                            // 对于Windows，setAsFrameless 效果较好，可以实现纯净的无边框。
                                            // 如果目标是完全的无边框浮动部件，setAsFrameless 是合适的。
      if (io.Platform.isWindows) { // 确保在Windows上是无边框的
          await windowManager.setAsFrameless();
      }
      // 对于 macOS, TitleBarStyle.hidden 已经处理了标题栏，setAsFrameless 会移除标准控制按钮。
      // 用户可以根据具体需求决定是否在 macOS 上也调用 setAsFrameless。
      // 如果调用了 setAsFrameless, 则需要自定义拖动和关闭逻辑。

      // 设置窗口位置到右上角
      // 注意：alignment: Alignment.topRight 应该已经处理了这个问题，
      // 但有时特定平台可能需要显式设置位置。
      // 我们首先依赖 alignment，如果不行再考虑下面的代码。
      // final currentPosition = await windowManager.getPosition();
      // final screenFrame = await windowManager.getScreenFrame();
      // if (screenFrame != null) {
      //   await windowManager.setPosition(Offset(screenFrame.width - 300, 0));
      // }
    });
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, // 移除 debug banner
      title: 'File Drop Target',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const MyHomePage(title: 'Drag Files Here'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  String _message = "Drag files to this area";
  bool _dragging = false; // 状态：是否有文件正在拖拽进入区域
  bool _processing = false; // 状态：是否正在处理文件

  Future<void> _handleDroppedFiles(List<XFile> files) async {
    if (files.isEmpty) return;

    setState(() {
      _processing = true;
      _message = "Processing files...";
    });

    try {
      final targetDirectory = await getApplicationDocumentsDirectory();
      final dropZoneDir = io.Directory(p.join(targetDirectory.path, "DroppedFiles"));
      if (!await dropZoneDir.exists()) {
        await dropZoneDir.create(recursive: true);
      }

      List<String> processedFileNames = [];
      // 考虑大文件复制可能阻塞UI线程，对于生产应用，建议使用Isolate进行后台处理。
      for (final file in files) {
        String fileName = p.basename(file.path);
        String destinationPath = p.join(dropZoneDir.path, fileName);

        // 处理文件名冲突：如果文件已存在，则添加数字后缀
        int count = 1;
        String fileNameWithoutExt = p.basenameWithoutExtension(destinationPath);
        String fileExt = p.extension(destinationPath);
        while (await io.File(destinationPath).exists()) {
          fileName = "${fileNameWithoutExt}_$count$fileExt";
          destinationPath = p.join(dropZoneDir.path, fileName);
          count++;
        }

        await io.File(file.path).copy(destinationPath);
        processedFileNames.add(fileName);
        print("Copied ${file.path} to $destinationPath");
      }
      setState(() {
        _message = "Files copied to:\n${dropZoneDir.path}\n\n";
        _message += processedFileNames.join("\n");
      });

    } catch (e) {
      print("Error processing files: $e");
      String errorMessage = "An error occurred while processing files.";
      if (e is io.FileSystemException) {
        errorMessage = "File system error: ${e.message}\nPath: ${e.path}";
      }
      setState(() {
        _message = errorMessage;
      });
    } finally {
      setState(() {
        _processing = false;
        // 等待一段时间后恢复初始消息
        Future.delayed(const Duration(seconds: 5), () {
          if (mounted && !_dragging && !_processing) { // 确保Widget仍然挂载且没有其他操作
             setState(() {
               _message = "Drag files to this area";
             });
          }
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DropTarget(
      onDragDone: (detail) async {
        if (_processing) return; // 如果正在处理，则忽略新的拖拽
        await _handleDroppedFiles(detail.files);
      },
      onDragEntered: (detail) {
        if (_processing) return;
        setState(() {
          _dragging = true;
          _message = "Release to drop files";
        });
      },
      onDragExited: (detail) {
        if (_processing) return;
        setState(() {
          _dragging = false;
          _message = "Drag files to this area";
        });
      },
      child: GestureDetector(
        onPanStart: (details) {
          windowManager.startDragging(); // 允许通过拖动内容来移动窗口
        },
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Container(
            decoration: BoxDecoration(
              color: _processing ? Colors.green.withOpacity(0.4) : (_dragging ? Colors.blue.withOpacity(0.4) : Colors.grey[300]), // 处理时、拖拽时、平时不同背景色
              borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _processing ? Colors.greenAccent : (_dragging ? Colors.blueAccent : Colors.grey),
              width: 2,
            )
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
              if (_processing)
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                )
              else
                Icon(
                  _dragging ? Icons.file_download_done_outlined : Icons.cloud_upload_outlined,
                  size: 50,
                  color: _dragging || _processing ? Colors.white : Colors.blueGrey,
                ),
                const SizedBox(height: 16),
                Text(
                  _message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                  color: _dragging || _processing ? Colors.white : Colors.blueGrey,
                ),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}
