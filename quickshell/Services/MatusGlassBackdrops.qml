pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

// Per-window registry sharing a single MatusGlassSource texture across sibling surfaces.
Item {
    id: root

    property var _entries: []

    function register(host, source, blurMax): void {
        if (!host || !source)
            return
        const key = (blurMax !== undefined && blurMax !== null) ? blurMax : null
        const next = []
        for (let i = 0; i < root._entries.length; i++) {
            const entry = root._entries[i]
            if (entry.source !== source && !(entry.host === host && entry.blurMax === key))
                next.push(entry)
        }
        next.push({
            "host": host,
            "source": source,
            "blurMax": key
        })
        root._entries = next
    }

    function unregister(hostOrSource, source, blurMax): void {
        if (!hostOrSource)
            return
        const isLegacy = source === undefined
        const targetSource = isLegacy ? hostOrSource : source
        const targetHost = isLegacy ? null : hostOrSource
        const hasBlur = !isLegacy && blurMax !== undefined && blurMax !== null
        const next = []
        let removed = false
        for (let i = 0; i < root._entries.length; i++) {
            const entry = root._entries[i]
            const match = isLegacy ? (entry.source === targetSource) : (entry.host === targetHost && (!targetSource || entry.source === targetSource) && (!hasBlur || entry.blurMax === blurMax))
            if (match)
                removed = true
            else
                next.push(entry)
        }
        if (removed)
            root._entries = next
    }

    function find(host, blurMax): Item {
        if (!host)
            return null
        const hasBlur = blurMax !== undefined && blurMax !== null
        for (let i = 0; i < root._entries.length; i++) {
            const entry = root._entries[i]
            if (entry.host === host && (!hasBlur || entry.blurMax === blurMax))
                return entry.source
        }
        return null
    }
}
