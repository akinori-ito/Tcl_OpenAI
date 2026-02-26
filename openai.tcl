package require json
package require json::write
package require autoproxy
package require tls

# Azure OpenAI Service の設定

set api_key "Your API Key"
set endpoint "Your Endpoint"
set version "Your version"
set deployment_name "Your deployment name"

set endpointurl "$endpoint/openai/deployments/$deployment_name/chat/completions?api-version=$version"

proc create_message {system_prompt} {
   set x {}
   if {"$system_prompt" ne ""} {
      lappend x [list system $system_prompt]
   }
   return $x
}

proc add_message0 {message type prompt} {
   lappend message [list $type $prompt]
   return $message
}

proc add_message {var type prompt} {
   upvar $var message
   lappend message [list $type $prompt]
}

proc message_to_json {message} {
   set json {}
   foreach p $message {
      set item [::json::write object \
	role [::json::write string [lindex $p 0]] \
	content [::json::write string [lindex $p 1]]]
      lappend json $item
   }
   return [::json::write array [join $json ,]]
}

# GPT モデルにリクエストを送信する関数
proc ask_gpt {prompt} {
    global api_key endpointurl deployment_name

    if {[llength $prompt] == 1} {
      set mesg [create_message {}]
      add_message mesg user $prompt
      set prompt $mesg
    }

    # リクエストの作成
    set body [json::write object \
      model [json::write string $deployment_name] \
      messages [message_to_json $prompt] \
    ]
    set body [encoding convertto utf-8 $body]
    # HTTP リクエストの送信
    ::autoproxy::init
    ::http::register https 443 ::autoproxy::tls_socket
    set header [list \
        "Content-Type" "application/json; charset=utf-8" \
        "api-key" $api_key] 
    set url $endpointurl
    set response [::http::geturl $url -query "$body" -headers $header]
    #puts [::http::code $response]
    # レスポンスの解析
    set ans [encoding convertfrom utf-8 [::http::data $response]]
    ::http::cleanup $response
    #puts $ans
    set ans [::json::json2dict $ans]
    set choices [dict get $ans choices]
    return [dict get [lindex $choices 0] message content]
}

# 関数の使用例
#set message [create_message ユーザと楽しいチャットをしてください]
#add_message message user こんにちは
##add_message message assistant こんにちは。何をお話しましょうか？
#add_message message user 最近は寒いですね
#set ans [ask_gpt $message]
#set ans [ask_gpt 100以下の素数を列挙してください]
#puts $ans
