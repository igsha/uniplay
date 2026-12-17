local params, logger, selfname = ...
local default_referer = "https://plapi.com"
-- https://plapi.cdnvideohub.com/api/v1/player/sv/playlist?pub=<pub>&aggr=<aggr>&id=<id>[&dubbing_code=<dubbing>][&episode=<ep>]
-- https://plapi.cdnvideohub.com/api/v1/player/sv/video/<vkId>?vt=...

if params.url:match("/video/%d+") then
    logger:info("Extract video from %s", params.url)
    local res = retry(lureq.get, params.url, {
        headers = {
            referer = params.referer,
        }
    })
    res = res:json()
    local url = fun.iter(res.sources):filter(function(k, v)
        return v ~= ""
    end):reduce(function(acc, k, v)
        logger:info("[%s] %s", k, v)
        return acc == nil and v or acc
    end, nil)

    return {
        url = url,
        title = params.title,
        fetcher = "mpv",
        type = "video",
    }
else
    logger:info("Extract %s", params.url)
    local res = retry(lureq.get, params.url, {
        headers = {
            referer = "https://plapi.com",
        }
    })
    res = res:json()

    logger:info("List voices (voice name, series count)")
    local title = #res.titleName > 100 and (res.titleName.sub(1, 100) .. "...") or res.titleName
    local list = fun.iter(res.items):reduce(function(acc, val)
        local voice = val.voiceStudio or val.voiceType
        if not acc[voice] then
            acc[voice] = {}
        end
        table.insert(acc[voice], {
            url = ("https://plapi.cdnvideohub.com/api/v1/player/sv/video/%s?vt=%s"):format(val.vkId, res.vt),
            title = ("%s %d-%d"):format(title, val.season, val.episode),
            hash = val.vkId,
            referer = default_referer,
            fetcher = selfname,
        })
        return acc
    end, {})

    return {
        list = fun.iter(list):map(function(k, v)
            return {
                title = ("%s (%d)"):format(k, #v),
                tablename = k,
                list = v,
                fetcher = "selector",
            }
        end):totable(),
        title = selfname,
        hashkey = "tablename",
        fetcher = "selector",
    }
end
