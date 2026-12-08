SELECT
    daily.SeasonYear AS "Season Year",
    daily.SeasonNumber AS "Season Number",
    CASE daily.SeasonNumber
        WHEN 1 THEN 'Winter'
        WHEN 2 THEN 'Spring'
        WHEN 3 THEN 'Summer'
        WHEN 4 THEN 'Fall'
    END AS "Season",
    daily.RouteShortName AS "Route Short Name",
    MAX(daily.RouteName) AS "Route Name",

    ROUND(
        AVG(CASE WHEN daily.DayType = 'Weekday' THEN daily.DailyRevenueMiles END),
        1
    ) AS "Average Daily Revenue Miles - Weekday",

    ROUND(
        AVG(CASE WHEN daily.DayType = 'Saturday' THEN daily.DailyRevenueMiles END),
        1
    ) AS "Average Daily Revenue Miles - Saturday",

    ROUND(
        AVG(CASE WHEN daily.DayType = 'Sunday' THEN daily.DailyRevenueMiles END),
        1
    ) AS "Average Daily Revenue Miles - Sunday",

    ROUND(SUM(daily.DailyRevenueMiles), 2) AS "Total Seasonal Revenue Miles",
    SUM(daily.DailyTripCount) AS "Total Trip Count",

    COUNT(CASE WHEN daily.DayType = 'Weekday' THEN 1 END)
        AS "Weekday Service Days",
    COUNT(CASE WHEN daily.DayType = 'Saturday' THEN 1 END)
        AS "Saturday Service Days",
    COUNT(CASE WHEN daily.DayType = 'Sunday' THEN 1 END)
        AS "Sunday Service Days"

FROM (
    SELECT
        trips.ServiceDate,
        trips.SeasonYear,
        trips.SeasonNumber,
        trips.DayType,
        trips.RouteShortName,
        MAX(trips.RouteName) AS RouteName,
        SUM(trips.CompletionRowMiles) AS DailyRevenueMiles,
        COUNT(DISTINCT trips.WorkItemKey) AS DailyTripCount

    FROM (
        SELECT
            CAST(dd.FullDate AS DATE) AS ServiceDate,

            CASE
                WHEN dd.Month = 12 THEN dd.Year + 1
                ELSE dd.Year
            END AS SeasonYear,

            CASE
                WHEN dd.Month IN (12, 1, 2) THEN 1
                WHEN dd.Month IN (3, 4, 5) THEN 2
                WHEN dd.Month IN (6, 7, 8) THEN 3
                WHEN dd.Month IN (9, 10, 11) THEN 4
            END AS SeasonNumber,

            CASE
                WHEN dd.DayName IN (
                    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'
                ) THEN 'Weekday'
                WHEN dd.DayName = 'Saturday' THEN 'Saturday'
                WHEN dd.DayName = 'Sunday' THEN 'Sunday'
            END AS DayType,

            r.RouteShortName,
            r.RouteName,
            wi.WorkItemKey,

            -- Convert odometer differences from meters to miles.
            CAST(
                wic.OdometerEnd - wic.OdometerStart AS DECIMAL(18, 4)
            ) / 1609.344 AS CompletionRowMiles

        FROM DateDimension dd
        INNER JOIN sch_WorkItem wi
            ON wi.ScheduledDateKey = dd.DateDimensionKey
        INNER JOIN sch_WorkItemCompleted wic
            ON wic.WorkItemKey = wi.WorkItemKey
        INNER JOIN sch_Route r
            ON r.RouteKey = wi.RouteKey
        INNER JOIN BlockItemType blit
            ON blit.BlockItemTypeKey = wi.BlockItemTypeKey

        WHERE dd.FullDate >= CAST('2026-01-01' AS DATETIME)
            AND dd.FullDate < CAST('2027-01-01' AS DATETIME)
            AND blit.BlockItemTypeCode = 2
            AND r.RouteShortName IN (
                '1','2x','10', '123', '123s', '170',
                '2', '20', '225', '240', '25',
                '26', '26s', '27', '3', '40','27x',
                '41', '42', '47', '48', '50','240x',
                '60','61','64', '65', '66', '67', '68'
            )
            AND wic.OdometerEnd > wic.OdometerStart
    ) trips

    GROUP BY
        trips.ServiceDate,
        trips.SeasonYear,
        trips.SeasonNumber,
        trips.DayType,
        trips.RouteShortName
) daily

GROUP BY
    daily.SeasonYear,
    daily.SeasonNumber,
    daily.RouteShortName
