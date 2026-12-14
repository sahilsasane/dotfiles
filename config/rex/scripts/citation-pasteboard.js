ObjC.import("AppKit")

function output(value) {
  const data = $(value).dataUsingEncoding($.NSUTF8StringEncoding)
  $.NSFileHandle.fileHandleWithStandardOutput.writeData(data)
}

function concealed(items) {
  for (let i = 0; i < items.count; i++) {
    const types = items.objectAtIndex(i).types
    for (let j = 0; j < types.count; j++) {
      if (types.objectAtIndex(j).js === "org.nspasteboard.ConcealedType") return true
    }
  }
  return false
}

function snapshot(board) {
  const count = Number(board.changeCount)
  const items = board.pasteboardItems
  if (concealed(items)) return { count }
  const saved = []
  for (let i = 0; i < items.count; i++) {
    const item = items.objectAtIndex(i), types = item.types, formats = []
    for (let j = 0; j < types.count; j++) {
      const type = types.objectAtIndex(j), data = item.dataForType(type)
      if (!data.isNil()) formats.push([type.js, data.base64EncodedStringWithOptions(0).js])
    }
    saved.push(formats)
  }
  if (Number(board.changeCount) !== count) throw Error("Clipboard changed during capture")
  return { count, items: saved }
}

function run(argv) {
  const board = $.NSPasteboard.generalPasteboard
  if (argv[0] === "save") {
    output(JSON.stringify(snapshot(board)))
    return
  }
  const data = $.NSFileHandle.fileHandleWithStandardInput.readDataToEndOfFile
  const previous = JSON.parse($.NSString.alloc.initWithDataEncoding(data, $.NSUTF8StringEncoding).js)
  const deadline = Date.now() + 500
  while (Number(board.changeCount) === previous.count) {
    if (Date.now() >= deadline) return
    delay(0.01)
  }
  const count = Number(board.changeCount)
  if (concealed(board.pasteboardItems)) return
  const text = board.stringForType($.NSPasteboardTypeString)
  const restore = (previous.items || []).map(formats => {
    const item = $.NSPasteboardItem.alloc.init
    for (const [type, encoded] of formats) {
      item.setDataForType($.NSData.alloc.initWithBase64EncodedStringOptions(encoded, 0), type)
    }
    return item
  })
  if (Number(board.changeCount) !== count) return
  if (previous.items) {
    board.clearContents
    if (restore.length) board.writeObjects($(restore))
  }
  if (!text.isNil()) output(text.js)
}
