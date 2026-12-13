import Cocoa
typealias AX = AXUIElement
func get(_ e:AX,_ key:String)->CFTypeRef? {
 var v:CFTypeRef?
 AXUIElementCopyAttributeValue(e,key as CFString,&v)
 return v
}
func str(_ e:AX,_ k:String)->String { get(e,k) as? String ?? "" }
func frame(_ e:AX)->CGRect {
 var p=CGPoint.zero,s=CGSize.zero
 if let a=get(e,"AXPosition"),let b=get(e,"AXSize"){
 AXValueGetValue(a as! AXValue,.cgPoint,&p)
 AXValueGetValue(b as! AXValue,.cgSize,&s)
 }
 return CGRect(origin:p,size:s)
}
struct Live {let text:String;let node:AX}
func readChat(_ id:pid_t)->[Live] {
 let root=AXUIElementCreateApplication(id)
 AXUIElementSetMessagingTimeout(root,0.5)
 _=AXUIElementSetAttributeValue(root,"AXManualAccessibility" as CFString,kCFBooleanTrue)
 guard let win=get(root,"AXFocusedWindow") else{return []}
 var list=[Live]()
 func visit(_ e:AX,_ depth:Int,_ inside:Bool)->[String]{
 guard depth<90 else{return []}
 let classes=get(e,"AXDOMClassList") as? [String] ?? []
 let bubble=classes.contains("bg-user-message") || classes.contains("user-message-bubble-color")
 if inside && str(e,"AXRole")=="AXStaticText"{return [str(e,"AXValue")]}
 var parts=[String]()
 for child in get(e,"AXChildren") as? [AX] ?? []{parts += visit(child,depth+1,inside || bubble)}
 if bubble && !parts.isEmpty {list.append(Live(text:parts.joined(separator:" "),node:e))}
 return parts
 }
 _=visit(win as! AX,0,false)
 return list
}
func key(_ s:String)->String{String(s.lowercased().replacingOccurrences(of:"&#x20;",with:"").filter{$0.isLetter || $0.isNumber}.prefix(64))}
func locate(_ pid:pid_t,_ titles:[String],_ index:Int)->CGRect?{
 let keys=titles.map(key)
 var last=""
 for _ in 0..<20 {
 guard NSRunningApplication(processIdentifier:pid)?.isActive==true else{return nil}
 var rows=readChat(pid)
 if rows.isEmpty {Thread.sleep(forTimeInterval:0.5);rows=readChat(pid)}
 let matches=rows.compactMap{r -> (Int,AX)? in
 let k=key(r.text)
 guard !k.isEmpty,let i=keys.firstIndex(of:k) else{return nil}
 return (i,r.node)
 }
 guard let closest=matches.min(by:{abs($0.0-index)<abs($1.0-index)}) else{return nil}
 let marker="\(closest.0) \(frame(closest.1))"
 if last==marker{return nil}
 last=marker
 guard AXUIElementPerformAction(closest.1,"AXScrollToVisible" as CFString) == .success else{return nil}
 Thread.sleep(forTimeInterval:0.45)
 let r=frame(closest.1)
 if closest.0==index && r.height>6{return r}
 }
 return nil
}
