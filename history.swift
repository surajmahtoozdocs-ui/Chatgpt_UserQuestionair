import Cocoa
let base=FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex")
func json(_ line:Substring)->[String:Any]? {try? JSONSerialization.jsonObject(with:Data(line.utf8)) as? [String:Any]}
func sessions()->[(String,String)]{
 let lines=(try? String(contentsOf:base.appendingPathComponent("session_index.jsonl"),encoding:.utf8)) ?? ""
 var seen=Set<String>()
 return lines.split(separator:"\n").reversed().compactMap{line in
 guard let x=json(line),let id=x["id"] as? String,UUID(uuidString:id) != nil,seen.insert(id).inserted else{return nil}
 return (id,x["thread_name"] as? String ?? id)
 }
}
func messages(_ id:String)->[String]{
 let dir=base.appendingPathComponent("sessions")
 guard let files=FileManager.default.enumerator(atPath:dir.path) else{return []}
 for case let path as String in files where path.hasSuffix(id+".jsonl"){
 guard let data=try? String(contentsOf:dir.appendingPathComponent(path),encoding:.utf8) else{continue}
 return data.split(separator:"\n").compactMap{line in
 guard line.contains("\"user\""),let x=json(line),x["type"] as? String=="response_item",let p=x["payload"] as? [String:Any],p["role"] as? String=="user",let content=p["content"] as? [[String:Any]] else{return nil}
 let t=content.compactMap{$0["text"] as? String}.joined(separator:"\n").trimmingCharacters(in:.whitespacesAndNewlines)
 return t.isEmpty || t.hasPrefix("<environment_context>") || t.hasPrefix("# AGENTS.md") ? nil:t
 }
 }
 return []
}
