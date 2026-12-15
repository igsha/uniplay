local params, logger = ...

logger:info("Download %s", params.url)
local res = retry(lureq.get, params.url)
local soup = lusoup.parse(res.text)
local url = fun.iter(soup:select("video source")):reduce(function(acc, val)
    local src = val:attr("src")
    logger:info("Extract src %s", src)
    return acc == nil and src or acc
end, nil)

dbg(url ~= nil)
return {
    url = url,
    title = params.title,
    type = "video",
}
