package hsc

import (
	"io"
	"os"
	"strings"
)

type taskLogMark struct {
	current os.FileInfo
	rotated os.FileInfo
}

// markTaskLog 记录任务开始前的日志文件及长度，轮转后仍能区分本次新增内容。
func markTaskLog() taskLogMark {
	logFileMu.Lock()
	defer logFileMu.Unlock()
	path := statePath("gcli.log")
	return taskLogMark{current: taskLogInfo(path), rotated: taskLogInfo(path + ".1")}
}

func taskLogInfo(name string) os.FileInfo {
	file, err := os.Open(name)
	if err != nil {
		return nil
	}
	defer file.Close()
	// Windows 的路径 Stat 会延迟读取文件标识，轮转后原路径可能已经指向新文件。
	info, _ := file.Stat()
	return info
}

func (mark taskLogMark) appended() string {
	logFileMu.Lock()
	defer logFileMu.Unlock()
	path := statePath("gcli.log")
	var text strings.Builder
	for _, name := range []string{path + ".1", path} {
		file, err := os.Open(name)
		if err != nil {
			continue
		}
		info, err := file.Stat()
		if err == nil {
			var offset int64
			for _, previous := range []os.FileInfo{mark.current, mark.rotated} {
				if previous != nil && os.SameFile(info, previous) && info.Size() >= previous.Size() {
					offset = previous.Size()
					break
				}
			}
			if _, err := file.Seek(offset, io.SeekStart); err == nil {
				_, _ = io.Copy(&text, file)
			}
		}
		_ = file.Close()
	}
	return text.String()
}
