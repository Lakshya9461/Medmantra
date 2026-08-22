import sys
from tests.test_inventory import test_fefo_single_batch, test_fefo_multiple_batches, test_fefo_insufficient_stock

def main():
    try:
        test_fefo_single_batch()
        print("test_fefo_single_batch passed")
        
        test_fefo_multiple_batches()
        print("test_fefo_multiple_batches passed")
        
        test_fefo_insufficient_stock()
        print("test_fefo_insufficient_stock passed")
        
        print("All FEFO tests passed successfully!")
    except Exception as e:
        print(f"Test failed: {e}")
        sys.exit(1)

if __name__ == "__main__":
    main()
