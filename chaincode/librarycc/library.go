package main

import (
        "encoding/json"
        "fmt"
        "strings"
        "time"
        "sort"
        "strconv"

        "github.com/hyperledger/fabric-contract-api-go/contractapi"
)

type SmartContract struct {
        contractapi.Contract
}

type BorrowRecord struct {
        BorrowID   string  `json:"borrowId"`
        BookID     string  `json:"bookId"`
        Title      string  `json:"title"`
        Publisher  string  `json:"publisher"`
        RentPrice  float64 `json:"rentPrice"`
        UserID     string  `json:"userId"`
        BorrowDate string  `json:"borrowDate"`
}
type BookBorrowStat struct {
    BookID      string  `json:"bookId"`
    Title       string  `json:"title"`
    Publisher   string  `json:"publisher"`
    BorrowCount int     `json:"borrowCount"`
    Revenue     float64 `json:"revenue"`
}
type PublisherMonthlyRevenue struct {
        Publisher   string  `json:"publisher"`
        Year        int     `json:"year"`
        Month       int     `json:"month"`
        TotalBorrow int     `json:"totalBorrow"`
        Revenue     float64 `json:"revenue"`
}
func (s *SmartContract) BorrowBook(
        ctx contractapi.TransactionContextInterface,
        bookID string,
        title string,
        publisher string,
        rentPrice float64,
        userID string,
) error {
	txTime, err := ctx.GetStub().GetTxTimestamp()
	if err != nil {
    		return err
	}

	borrowDate := time.Unix(txTime.Seconds, int64(txTime.Nanos)).UTC().Format(time.RFC3339)
        record := BorrowRecord{
                BorrowID:   ctx.GetStub().GetTxID(),
                BookID:     bookID,
                Title:      title,
                Publisher:  publisher,
                RentPrice:  rentPrice,
                UserID:     userID,
                BorrowDate: borrowDate,
        }

        recordJSON, err := json.Marshal(record)
        if err != nil {
                return err
        }

        return ctx.GetStub().PutState("BORROW_"+record.BorrowID, recordJSON)
}

func (s *SmartContract) GetOneBorrow(
        ctx contractapi.TransactionContextInterface,
        borrowID string,
) (*BorrowRecord, error) {

        data, err := ctx.GetStub().GetState("BORROW_" + borrowID)
        if err != nil {
                return nil, err
        }

        if data == nil {
                return nil, fmt.Errorf("borrow record %s not found", borrowID)
        }

        var record BorrowRecord
        err = json.Unmarshal(data, &record)
        if err != nil {
                return nil, err
        }

        return &record, nil
}

func (s *SmartContract) GetAllBorrowRecords(ctx contractapi.TransactionContextInterface) ([]*BorrowRecord, error) {
        resultsIterator, err := ctx.GetStub().GetStateByRange("", "")
        if err != nil {
                return nil, err
        }
        defer resultsIterator.Close()

        var records []*BorrowRecord

        for resultsIterator.HasNext() {
                result, err := resultsIterator.Next()
                if err != nil {
                        return nil, err
                }

                if !strings.HasPrefix(result.Key, "BORROW_") {
                        continue
                }

                var record BorrowRecord
                if err := json.Unmarshal(result.Value, &record); err == nil {
                        records = append(records, &record)
                }
        }

        return records, nil
}

func (s *SmartContract) GetBorrowByPublisher(
        ctx contractapi.TransactionContextInterface,
        publisher string,
) ([]*BorrowRecord, error) {

        resultsIterator, err := ctx.GetStub().GetStateByRange("", "")
        if err != nil {
                return nil, err
        }
        defer resultsIterator.Close()

        var records []*BorrowRecord

        for resultsIterator.HasNext() {
                result, err := resultsIterator.Next()
                if err != nil {
                        return nil, err
                }

                if !strings.HasPrefix(result.Key, "BORROW_") {
                        continue
                }

                var record BorrowRecord
                if err := json.Unmarshal(result.Value, &record); err != nil {
                        continue
                }

                if record.Publisher == publisher {
                        records = append(records, &record)
                }
        }

        return records, nil
}


func (s *SmartContract) HasActiveBorrow(
    ctx contractapi.TransactionContextInterface,
    bookID string,
    userID string,
) (bool, error) {

    resultsIterator, err := ctx.GetStub().GetStateByRange("", "")
    if err != nil {
        return false, err
    }
    defer resultsIterator.Close()

    for resultsIterator.HasNext() {
        result, err := resultsIterator.Next()
        if err != nil {
            return false, err
        }

        if !strings.HasPrefix(result.Key, "BORROW_") {
            continue
        }

        var record BorrowRecord
        if err := json.Unmarshal(result.Value, &record); err != nil {
            continue
        }

        if record.BookID == bookID &&
           record.UserID == userID {

            borrowTime, err := time.Parse(
                time.RFC3339,
                record.BorrowDate,
            )
            if err != nil {
                continue
            }

            expireTime := borrowTime.AddDate(0, 0, 14)

            if time.Now().Before(expireTime) {
                return true, nil
            }
        }
    }

    return false, nil
}
func (s *SmartContract) GetTop10BorrowedBooks(
        ctx contractapi.TransactionContextInterface,
) ([]*BookBorrowStat, error) {

        resultsIterator, err := ctx.GetStub().GetStateByRange("", "")
        if err != nil {
                return nil, err
        }
        defer resultsIterator.Close()

        bookMap := make(map[string]*BookBorrowStat)

        for resultsIterator.HasNext() {
                result, err := resultsIterator.Next()
                if err != nil {
                        return nil, err
                }

                if !strings.HasPrefix(result.Key, "BORROW_") {
                        continue
                }

                var record BorrowRecord
                if err := json.Unmarshal(result.Value, &record); err != nil {
                        continue
                }

                // Gom nhóm theo BookID
                key := record.BookID

                if _, exists := bookMap[key]; !exists {
                        bookMap[key] = &BookBorrowStat{
                                BookID:      record.BookID,
                                Title:       record.Title,
                                Publisher:   record.Publisher,
                                BorrowCount: 0,
                                Revenue:     0,
                        }
                }

                bookMap[key].BorrowCount++
                bookMap[key].Revenue += record.RentPrice
        }

        var stats []*BookBorrowStat
        for _, stat := range bookMap {
                stats = append(stats, stat)
        }

        sort.Slice(stats, func(i, j int) bool {
                if stats[i].BorrowCount == stats[j].BorrowCount {
                        return stats[i].BookID < stats[j].BookID
                }
                return stats[i].BorrowCount > stats[j].BorrowCount
        })

        if len(stats) > 10 {
                stats = stats[:10]
        }

        return stats, nil
}
func (s *SmartContract) GetTop5BorrowedBooksByPublisher(
        ctx contractapi.TransactionContextInterface,
        publisher string,
) ([]*BookBorrowStat, error) {

        resultsIterator, err := ctx.GetStub().GetStateByRange("", "")
        if err != nil {
                return nil, err
        }
        defer resultsIterator.Close()

        bookMap := make(map[string]*BookBorrowStat)

        for resultsIterator.HasNext() {
                result, err := resultsIterator.Next()
                if err != nil {
                        return nil, err
                }

                if !strings.HasPrefix(result.Key, "BORROW_") {
                        continue
                }

                var record BorrowRecord
                if err := json.Unmarshal(result.Value, &record); err != nil {
                        continue
                }

                if record.Publisher != publisher {
                        continue
                }

                key := record.BookID

                if _, exists := bookMap[key]; !exists {
                        bookMap[key] = &BookBorrowStat{
                                BookID:      record.BookID,
                                Title:       record.Title,
                                Publisher:   record.Publisher,
                                BorrowCount: 0,
                                Revenue:     0,
                        }
                }

                bookMap[key].BorrowCount++
                bookMap[key].Revenue += record.RentPrice
        }

        var stats []*BookBorrowStat
        for _, stat := range bookMap {
                stats = append(stats, stat)
        }

        sort.Slice(stats, func(i, j int) bool {
                if stats[i].BorrowCount == stats[j].BorrowCount {
                        return stats[i].BookID < stats[j].BookID
                }
                return stats[i].BorrowCount > stats[j].BorrowCount
        })

        if len(stats) > 5 {
                stats = stats[:5]
        }

        return stats, nil
}
func (s *SmartContract) GetMonthlyRevenueByPublisher(
        ctx contractapi.TransactionContextInterface,
        publisher string,
        yearStr string,
        monthStr string,
) (*PublisherMonthlyRevenue, error) {

        year, err := strconv.Atoi(yearStr)
        if err != nil {
                return nil, fmt.Errorf("invalid year: %s", yearStr)
        }

        month, err := strconv.Atoi(monthStr)
        if err != nil {
                return nil, fmt.Errorf("invalid month: %s", monthStr)
        }

        if month < 1 || month > 12 {
                return nil, fmt.Errorf("month must be from 1 to 12")
        }

        resultsIterator, err := ctx.GetStub().GetStateByRange("", "")
        if err != nil {
                return nil, err
        }
        defer resultsIterator.Close()

        revenue := &PublisherMonthlyRevenue{
                Publisher:   publisher,
                Year:        year,
                Month:       month,
                TotalBorrow: 0,
                Revenue:     0,
        }

        for resultsIterator.HasNext() {
                result, err := resultsIterator.Next()
                if err != nil {
                        return nil, err
                }

                if !strings.HasPrefix(result.Key, "BORROW_") {
                        continue
                }

                var record BorrowRecord
                if err := json.Unmarshal(result.Value, &record); err != nil {
                        continue
                }

                if record.Publisher != publisher {
                        continue
                }

                borrowTime, err := time.Parse(time.RFC3339, record.BorrowDate)
                if err != nil {
                        continue
                }

                if borrowTime.Year() == year && int(borrowTime.Month()) == month {
                        revenue.TotalBorrow++
                        revenue.Revenue += record.RentPrice
                }
        }

        return revenue, nil
}
func (s *SmartContract) GetBorrowsByPublisherAndMonth(
        ctx contractapi.TransactionContextInterface,
        publisher string,
        yearStr string,
        monthStr string,
) ([]*BorrowRecord, error) {

        year, err := strconv.Atoi(yearStr)
        if err != nil {
                return nil, fmt.Errorf("invalid year: %s", yearStr)
        }

        month, err := strconv.Atoi(monthStr)
        if err != nil {
                return nil, fmt.Errorf("invalid month: %s", monthStr)
        }

        if month < 1 || month > 12 {
                return nil, fmt.Errorf("month must be from 1 to 12")
        }

        resultsIterator, err := ctx.GetStub().GetStateByRange("", "")
        if err != nil {
                return nil, err
        }
        defer resultsIterator.Close()

        var records []*BorrowRecord

        for resultsIterator.HasNext() {
                result, err := resultsIterator.Next()
                if err != nil {
                        return nil, err
                }

                if !strings.HasPrefix(result.Key, "BORROW_") {
                        continue
                }

                var record BorrowRecord
                if err := json.Unmarshal(result.Value, &record); err != nil {
                        continue
                }

                if record.Publisher != publisher {
                        continue
                }

                borrowTime, err := time.Parse(time.RFC3339, record.BorrowDate)
                if err != nil {
                        continue
                }

                if borrowTime.Year() == year && int(borrowTime.Month()) == month {
                        records = append(records, &record)
                }
        }

        return records, nil
}
func main() {
        chaincode, err := contractapi.NewChaincode(new(SmartContract))
        if err != nil {
                panic(fmt.Sprintf("Error creating chaincode: %v", err))
        }

        if err := chaincode.Start(); err != nil {
                panic(fmt.Sprintf("Error starting chaincode: %v", err))
        }
}
