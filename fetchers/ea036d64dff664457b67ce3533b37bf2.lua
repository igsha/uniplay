local params, logger, selfname = ...

local result = {
    url = params.url,
    title = params.title,
}

if params.url:match("/video.php%?id=%d+") then
    logger:info("Redirect %s to fetcher [iframe]", params.url)
    result.fetchers = {"iframe", "auto", "mpv"}
else
    logger:info("Redirect %s to [ralode]", params.url)
    result.fetchers = {"ralode", selfname}
end

return result
