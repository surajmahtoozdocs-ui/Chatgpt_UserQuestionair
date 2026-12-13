import Cocoa
struct Item {let title:String}
class Navigator:NSObject,NSTableViewDataSource,NSTableViewDelegate {
 let panel=NSPanel(contentRect:NSRect(x:0,y:0,width:306,height:520),styleMask:[.titled,.closable,.resizable,.nonactivatingPanel],backing:.buffered,defer:false)
 let table=NSTableView(), info=NSTextField(wrappingLabelWithString:""), button=NSButton()
 var items=[Item](),busy=false,pid:pid_t=0
 let picker=NSPopUpButton()
 var jumping=false,notice=Date.distantPast
 var ids=[String]()
 var selected=""
 let glow=NSWindow(contentRect:.zero,styleMask:.borderless,backing:.buffered,defer:false)
 func start(){
 panel.title="My Questions"
 panel.level = .floating
 panel.hidesOnDeactivate=false
 panel.isReleasedWhenClosed=false
 panel.minSize=NSSize(width:265,height:250)
 let screen=NSScreen.main!.visibleFrame
 panel.setFrameTopLeftPoint(NSPoint(x:screen.maxX-12,y:screen.maxY-36))
 let scroll=NSScrollView()
 scroll.hasVerticalScroller=true
 let col=NSTableColumn(identifier:NSUserInterfaceItemIdentifier("question"))
 col.width=272
 table.addTableColumn(col)
 table.headerView=nil
 table.rowHeight=54
 table.columnAutoresizingStyle = .lastColumnOnlyAutoresizingStyle
 table.delegate=self;table.dataSource=self;table.target=self;table.doubleAction=#selector(jump)
 scroll.documentView=table
 info.font = .systemFont(ofSize:12)
 info.textColor = .secondaryLabelColor
 button.target=self;button.action=#selector(refresh);button.bezelStyle = .rounded
 picker.target=self;picker.action=#selector(selectChat);picker.widthAnchor.constraint(equalToConstant:265).isActive=true
 let stack=NSStackView(views:[picker,info,scroll,button])
 stack.orientation = .vertical;stack.spacing=10
 stack.translatesAutoresizingMaskIntoConstraints=false
 let v=panel.contentView!
 v.addSubview(stack)
 NSLayoutConstraint.activate([stack.topAnchor.constraint(equalTo:v.topAnchor,constant:12),stack.bottomAnchor.constraint(equalTo:v.bottomAnchor,constant:-12),stack.leadingAnchor.constraint(equalTo:v.leadingAnchor,constant:12),stack.trailingAnchor.constraint(equalTo:v.trailingAnchor,constant:-12),scroll.widthAnchor.constraint(equalTo:stack.widthAnchor),info.widthAnchor.constraint(equalTo:stack.widthAnchor)])
 glow.isOpaque=false;glow.backgroundColor=NSColor.systemYellow.withAlphaComponent(0.33);glow.ignoresMouseEvents=true;glow.level = .floating
 panel.orderFrontRegardless()
 NotificationCenter.default.addObserver(forName:NSWindow.willCloseNotification,object:panel,queue:.main){_ in NSApp.terminate(nil)}
 tick()
 Timer.scheduledTimer(withTimeInterval:3,repeats:true){_ in self.tick()}
 }
 @objc func selectChat(){
 guard ids.indices.contains(picker.indexOfSelectedItem) else{return}
 selected=ids[picker.indexOfSelectedItem];items=[];table.reloadData();tick()
 }
 @objc func refresh(){tick()}
 func tick(){
 if let a=NSWorkspace.shared.frontmostApplication,["com.openai.codex","com.openai.chat"].contains(a.bundleIdentifier ?? ""){pid=a.processIdentifier}
 guard !busy && !jumping && Date()>notice else{return}
 busy=true;button.title="Refresh"
 let wanted=selected, target=pid
 DispatchQueue.global(qos:.utility).async{
 let chats=sessions()
 let id=chats.contains{$0.0==wanted} ? wanted : chats.first?.0 ?? ""
 var result=messages(id)
 if target>0 && AXIsProcessTrusted(){
 let live=readChat(target).map{$0.text}
 if !live.isEmpty && !live.contains(where:{t in result.contains{key($0)==key(t) && key(t).count>8}}){result=live}
 }
 let display=result
 DispatchQueue.main.async{
 self.busy=false
 guard wanted==self.selected else{self.tick();return}
 self.selected=id
 if self.ids != chats.map({$0.0}){
 self.ids=chats.map{$0.0};self.picker.removeAllItems()
 for (i,c) in chats.enumerated(){self.picker.addItem(withTitle:"\(i+1) · "+c.1)}
 self.picker.selectItem(at:self.ids.firstIndex(of:id) ?? -1)
 }
 if self.jumping{return}
 if display != self.items.map({$0.title}){self.items=display.map{Item(title:$0)};self.table.reloadData()}
 self.info.stringValue="\(display.count) messages · Double-click to jump in the open chat." + (AXIsProcessTrusted() ? "" : " macOS reports no access. Remove the old entry and add this app again.")
 }
 }
 }
 func numberOfRows(in tableView:NSTableView)->Int{items.count}
 func tableView(_ tableView:NSTableView,viewFor tableColumn:NSTableColumn?,row:Int)->NSView?{
 let label=NSTextField(wrappingLabelWithString:"\(row+1).  "+items[row].title)
 label.maximumNumberOfLines=3;label.lineBreakMode = .byTruncatingTail;label.toolTip=items[row].title
 return label
 }
 @objc func jump(){
 let i=table.clickedRow
 guard items.indices.contains(i),let a=NSRunningApplication(processIdentifier:pid),["com.openai.codex","com.openai.chat"].contains(a.bundleIdentifier ?? "") else{info.stringValue="Click inside the matching chat first.";return}
 guard AXIsProcessTrusted() else{info.stringValue="Access unavailable. In Accessibility, remove the old QuestionNavigator entry and add this app again.";notice=Date().addingTimeInterval(6);return}
 guard !jumping else{return}
 jumping=true
 info.stringValue="Looking for question \(i+1)…"
 let titles=items.map{$0.title}
 let target=pid
 a.activate()
 DispatchQueue.global(qos:.userInitiated).asyncAfter(deadline:.now()+0.2){
 let rect=locate(target,titles,i)
 DispatchQueue.main.async{
 self.jumping=false;self.notice=Date().addingTimeInterval(4)
 guard let r=rect,a.isActive else{self.info.stringValue="Question not loaded. Open the matching chat and scroll closer, then double-click again.";return}
 self.info.stringValue="Question \(i+1) of \(titles.count)"
 self.glow.setFrame(NSRect(x:r.minX,y:NSScreen.screens[0].frame.height-r.maxY,width:r.width,height:r.height),display:true)
 self.glow.orderFrontRegardless()
 DispatchQueue.main.asyncAfter(deadline:.now()+1.3){self.glow.orderOut(nil)}
 }
 }
 }
}
let app=NSApplication.shared
let navigator=Navigator()
navigator.start()
app.run()
